package io.github.yildizib.mirrorline.voice;

import android.content.*;
import android.media.AudioManager;
import android.os.*;
import android.telecom.TelecomManager;
import android.telephony.TelephonyManager;
import rikka.shizuku.Shizuku;
import javax.net.ssl.SSLSocket;
import java.net.*;
import java.io.*;
import java.security.SecureRandom;
import java.util.concurrent.atomic.AtomicBoolean;

// Only the phone that received a local Answer gesture can create a listener.
// The ringing SIM phone must authenticate to that listener before answering.
final class Session {
    final String id;
    final HandsetService service;
    final boolean source;
    final long generation;
    final AtomicBoolean closed=new AtomicBoolean();
    private final AtomicBoolean ending=new AtomicBoolean();
    private final Handler timer=new Handler(Looper.getMainLooper());
    private final Object writer=new Object();
    private volatile Socket raw;
    private volatile ServerSocket server;
    private volatile AudioPipe pipe;
    private volatile IBinder binder;
    private volatile OutputStream tx;
    private volatile boolean answered;
    volatile boolean live;
    volatile long started;
    volatile boolean muted, redirected;
    private volatile long lastSent, lastReceived;
    private Shizuku.UserServiceArgs args;
    private Link.Invitation target;
    SSLSocket controlOwner;
    private SSLSocket desktop;
    boolean isDesktop(){return desktop!=null;}
    void acceptDesktop(SSLSocket connection) {
        raw=desktop=connection;
        connect(null,false,null);
    }
    private final Context app=Voice.app;
    private final PowerManager.WakeLock lock;
    private final AudioManager audio;

    Session(String id,HandsetService service,long generation) {
        this.id=id; this.service=service; this.generation=generation;
        source=service==null;
        audio=app.getSystemService(AudioManager.class);
        lock=app.getSystemService(PowerManager.class).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK,
                "MirrorLine:Conversation");
        lock.setReferenceCounted(false);
        lock.acquire();
        // Deadline only covers setup, never the duration of the conversation.
        timer.postDelayed(() -> {
            if(!live)stop("Ses bağlantısı kurulamadı. Wi-Fi ve Shizuku’yu kontrol et.");
        },22000);
    }
    private final ServiceConnection connection=new ServiceConnection() {
        public void onServiceConnected(ComponentName name,IBinder b) {
            if(closed.get())return;
            binder=b;
            new Thread(Session.this::dial,"ml-source").start();
        }
        public void onServiceDisconnected(ComponentName name){stop("Shizuku bağlantısı kesildi.");}
    };
    private boolean sharedOnly;
    private String controlPeer;
    void connect(Link.Invitation target,boolean sharedOnly,String controlPeer) {
        this.controlPeer=controlPeer;
        this.target=target;
        this.sharedOnly=sharedOnly;
        args=new Shizuku.UserServiceArgs(new ComponentName(app,CallService.class))
                .daemon(false).version(10).processNameSuffix("callaudio");
        Shizuku.bindUserService(args,connection);
    }
    void listen() {
        new Thread(() -> {
            try {
                Wifi wifi=new Wifi(app);
                Wifi.Identity keys=new Wifi.Identity();
                try(ServerSocket listener=new ServerSocket()) {
                    server=listener;
                    if(closed.get())return;
                    listener.bind(new InetSocketAddress(wifi.local,0),1);
                    listener.setSoTimeout(14500);
                    byte[] token=new byte[32];new SecureRandom().nextBytes(token);
                    Link.Invitation invitation=new Link.Invitation(wifi.local,listener.getLocalPort(),keys.pin,token);
                    timer.post(() -> Voice.invite(this,invitation.encode()));
                    try(Socket s=listener.accept()) {
                        raw=s;
                        listener.close();
                        if(closed.get())return;
                        if(!wifi.sameLan(s.getInetAddress()))throw new IOException("Aynı Wi-Fi ağı gerekli.");
                        try(SSLSocket tls=Link.secure(s,keys.tls,true,invitation)) {
                            chat(tls);
                        }
                    }
                }
            } catch(Exception | LinkageError e){failed(e);}
        },"ml-handset").start();
    }
    private void dial() {
        try {
            AudioPipe.Remote.transact(binder,CallService.CHECK,null);
            if(desktop!=null) {
                try(SSLSocket socket=desktop) {
                    if(!Voice.stillRinging(this)){stop(null);return;}
                    chat(socket);
                }
                return;
            }
            try(Socket s=Wifi.voiceSocket(app,target.ip,controlPeer)) {
                raw=s;
                if(!Voice.stillRinging(this)) {stop(null);return;}
                s.connect(new InetSocketAddress(target.ip,target.port),5000);
                try(SSLSocket tls=Link.secure(s,Link.client(target.pin),false,target)) {
                    chat(tls);
                }
            }
        } catch(Exception | LinkageError e) {failed(e);}
    }
    @SuppressWarnings("deprecation")
    private void pickUp() throws IOException {
        TelephonyManager tm=app.getSystemService(TelephonyManager.class);
        if(!Voice.stillRinging(this) || !Voice.authorized()
                || tm.getCallState()!=TelephonyManager.CALL_STATE_RINGING
                || inPhoneMode())
            throw new EOFException();
        app.getSystemService(TelecomManager.class).acceptRingingCall(android.telecom.VideoProfile.STATE_AUDIO_ONLY);
        answered=true;
        long till=SystemClock.elapsedRealtime()+6500;
        while(Voice.matches(this)&&SystemClock.elapsedRealtime()<till) {
            if(tm.getCallState()==TelephonyManager.CALL_STATE_OFFHOOK
                    && audio.getMode()==AudioManager.MODE_IN_CALL)return;
            SystemClock.sleep(60);
        }
        throw new IOException("Hücresel görüşme etkinleşmedi.");
    }
    private AudioPipe.Remote openLine() throws Exception {
        if(!Voice.matches(this) || !answered || !Voice.authorized())throw new EOFException();
        if(sharedOnly)return new AudioPipe.Remote(binder,false);
        try {
            AudioPipe.Remote remote=new AudioPipe.Remote(binder,true);
            redirected=true;
            return remote;
        } catch (IOException rejected) {
            // Open the known-working path only after the previous stream was
            // closed, and only within this same authenticated, answered call.
            long until=SystemClock.elapsedRealtime()+1400;
            TelephonyManager tm=app.getSystemService(TelephonyManager.class);
            do {
                if(!Voice.matches(this) || !Voice.authorized() || !answered ||
                        tm.getCallState()!=TelephonyManager.CALL_STATE_OFFHOOK ||
                        binder==null || !binder.isBinderAlive())throw rejected;
                if(audio.getMode()==AudioManager.MODE_IN_CALL) {
                    redirected=false;
                    return new AudioPipe.Remote(binder,false);
                }
                SystemClock.sleep(50);
            } while(SystemClock.elapsedRealtime()<until);
            throw rejected;
        }
    }
    private void chat(SSLSocket tls) throws Exception {
        if(closed.get())return;
        tls.setSoTimeout(11500);
        DataInputStream in=new DataInputStream(tls.getInputStream());
        OutputStream out=tls.getOutputStream();
        if(source) {
            if(in.read()!=1)throw new EOFException();
            pickUp();
        }
        if(closed.get())return;
        try(AudioPipe endpoint=source ? openLine():new AudioPipe.Handset(app)) {
            pipe=endpoint;
            if(closed.get())return;
            // An older source signalled 1. Never describe that path as isolated.
            out.write(source && redirected?3:1);out.flush();
            if(!source) {
                int mode=in.read();
                if(mode!=1 && mode!=3)throw new IOException("Ses açılamadı. SIM kartlı telefonu kontrol et.");
                redirected=mode==3;
            }
            android.util.Log.i("MirrorLineAudio",redirected?"route=redirect":"route=shared");
            if(closed.get())return;
            tx=out;
            tls.setSoTimeout(4800);
            started=SystemClock.elapsedRealtime();
            live=true;
            lastSent=lastReceived=SystemClock.elapsedRealtime();
            timer.post(this::watch);
            timer.post(() -> Voice.refresh(this));
            new Thread(() -> send(endpoint,out),"ml-transmit").start();
            android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_AUDIO);
            byte[] frame=new byte[Link.FRAME];
            while(!closed.get()) {
                int kind=in.read();
                if(kind==2 && source) {
                    ending.set(true);
                    boolean accepted=hangup();
                    android.util.Log.i("MirrorLineAudio","end accepted="+accepted);
                    synchronized(writer) {out.write(accepted?4:5);out.flush();}
                    return;
                }
                if(!source && ending.get() && (kind==4 || kind==5)) {
                    if(kind==5)stop("Arama kapatılamadı. SIM kartlı telefonu kontrol et.");
                    return;
                }
                if(kind!=1)throw new EOFException();
                in.readFully(frame);
                if(closed.get())break;
                if(!ending.get())endpoint.write(frame);
                lastReceived=SystemClock.elapsedRealtime();
            }
        } catch(Exception | LinkageError e) {failed(e);}
        finally {stop(null);}
    }
    private void send(AudioPipe endpoint,OutputStream out) {
        try {
            android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_AUDIO);
            byte[] frame=new byte[Link.FRAME],packet=new byte[Link.FRAME+1];
            packet[0]=1;
            while (!closed.get() && !ending.get()) {
                endpoint.read(frame);
                if(closed.get()||ending.get())break;
                Pcm.fillPacket(frame,packet,!source && muted);
                synchronized(writer){
                    if(closed.get()||ending.get())break;
                    out.write(packet);out.flush();
                }
                lastSent=SystemClock.elapsedRealtime();
            }
        } catch(Exception | LinkageError e){failed(e);}
    }
    private void watch() {
        if(closed.get())return;
        if(source && (!Voice.matches(this)||!Voice.authorized())) {stop(null);return;}
        if(source && audio.getMode()!=(redirected?AudioManager.MODE_CALL_REDIRECT:AudioManager.MODE_IN_CALL)) {
            stop(inPhoneMode()?"Ses yolu değişti. SIM kartlı telefonu kontrol et.":null);return;
        }
        if(SystemClock.elapsedRealtime()-Math.min(lastSent,lastReceived)>5200) {
            stop("Ses bağlantısı kesildi. Aramayı SIM kartlı telefondan kontrol et.");return;
        }
        timer.postDelayed(this::watch,900);
    }
    void requestEnd() {
        if(!live || source || !ending.compareAndSet(false,true))return;
        // Closing a socket with unread downlink data can reset the connection
        // before the peer reads the end command. Keep draining until ACK/EOF.
        muted=true;
        timer.postDelayed(() -> stop("Aramanın kapandığını SIM kartlı telefondan kontrol et."),2500);
        new Thread(() -> {
            try {synchronized(writer){if(!closed.get()){tx.write(2);tx.flush();}}}
            catch(Exception ignored) {stop("Bağlantı kesildi. Aramayı SIM kartlı telefondan kontrol et.");}
        },"ml-end").start();
    }
    boolean isEnding(){return ending.get();}
    boolean speakerActive() {
        return pipe instanceof AudioPipe.Handset h && h.speakerActive();
    }
    boolean toggleSpeaker() {
        return live && !source && !closed.get() && pipe instanceof AudioPipe.Handset h
                && h.speaker(!h.speakerActive());
    }
    private boolean inPhoneMode() {
        int mode=audio.getMode();
        return mode==AudioManager.MODE_IN_CALL || mode==AudioManager.MODE_CALL_REDIRECT;
    }
    @SuppressWarnings("deprecation")
    private boolean hangup() {
        if(source && answered && live && Voice.matches(this)
                && app.getSystemService(TelephonyManager.class).getCallState()==TelephonyManager.CALL_STATE_OFFHOOK
                && inPhoneMode())
            return app.getSystemService(TelecomManager.class).endCall();
        return false;
    }
    private void failed(Throwable failure) {
        if(closed.get())return;
        android.util.Log.w("MirrorLineAudio","source="+source+" answered="+answered+
                " live="+live+" type="+failure.getClass().getSimpleName());
        if(live && source && !inPhoneMode()){stop(null);return;}
        if(live && failure instanceof EOFException){stop(null);return;}
        String reason= failure instanceof SocketTimeoutException ? "Ses bağlantısı zaman aşımına uğradı."
                : failure instanceof IOException && !(failure instanceof SocketException)
                && !(failure instanceof javax.net.ssl.SSLException) && failure.getMessage()!=null ?
                failure.getMessage() : "Ses bağlantısı kurulamadı. İzinleri ve Wi-Fi ağını kontrol et.";
        stop(reason);
    }
    void stop(String error) {
        if(!closed.compareAndSet(false,true))return;
        timer.removeCallbacksAndMessages(null);
        new Thread(() -> {
            try {if(server!=null)server.close();}catch(Exception ignored){}
            try {if(raw!=null)raw.close();}catch(Exception ignored){}
            try {if(pipe!=null)pipe.close();}catch(Exception ignored){}
            Voice.main.post(() -> {
                try {if(args!=null)Shizuku.unbindUserService(args,connection,true);}
                catch(Exception ignored){}
                if(lock.isHeld())lock.release();
                Voice.finished(this,error);
            });
        },"ml-teardown").start();
    }
}

package io.github.yildizib.mirrorline.voice;

import android.content.*;
import android.content.pm.PackageManager;
import android.media.*;
import android.os.*;
import java.io.IOException;
import java.lang.reflect.InvocationTargetException;

// A non-daemon Shizuku UserService. No network, storage or call-control code here.
// Only the owning app UID may request operations. Opening is limited to MODE_IN_CALL.
public final class CallService extends Binder {
    static final String NAME="io.github.yildizib.mirrorline.voice.CallService";
    static final int CHECK=1, OPEN=2, READ=3, WRITE=4, CLOSE=5, OPEN_SHARED=6;
    private static final int DESTROY=16777115;
    private final int owner;
    private final Context context;
    private volatile AudioPipe.Hardware phone;
    private volatile long lastRead, lastWrite;
    private AudioManager manager;
    private boolean ownsMode;
    private boolean legacy;
    private Context audioContext;
    private String stage;

    public CallService(Context c) {
        context=c;
        owner=c.getApplicationInfo().uid;
    }
    // A Shizuku UserService loads the client's code but its Linux process
    // belongs to adb shell. Derive attribution solely from that process.
    private Context ownAudioContext() throws Exception {
        final int uid=android.os.Process.myUid();
        final int pid=android.os.Process.myPid();
        final PackageManager pm=context.getPackageManager();
        final String[] packages=pm.getPackagesForUid(uid);
        if (uid!=2000 || packages==null || packages.length!=1
                || !"com.android.shell".equals(packages[0])
                || pm.getPackageUid(packages[0],0)!=uid)
            throw new IOException("Shizuku işlem kimliği doğrulanamadı.");
        final String name=packages[0];
        final Context base=context.createPackageContext(name,0);
        if (base.getApplicationInfo().uid!=uid) throw new IOException("Hizmet paketi uyuşmuyor.");
        if (base.getAttributionSource().getUid()==uid
                && name.equals(base.getAttributionSource().getPackageName())) return base;
        // createPackageContext can inherit the code loader's op package.
        final AttributionSource source=new AttributionSource.Builder(uid).setPid(pid)
                .setPackageName(name).build();
        return new ContextWrapper(base) {
            @Override public String getOpPackageName() { return name; }
            @Override public AttributionSource getAttributionSource() { return source; }
        };
    }
    private static void redirect(Object builder) throws Exception {
        int pstn=AudioManager.class.getField("CALL_REDIRECT_PSTN").getInt(null);
        builder.getClass().getMethod("setCallRedirectionMode",int.class).invoke(builder,pstn);
    }
    private AudioRecord.Builder inputBuilder() throws Exception {
        AudioRecord.Builder b=new AudioRecord.Builder().setContext(audioContext)
                .setAudioSource(MediaRecorder.AudioSource.VOICE_DOWNLINK)
                .setAudioFormat(AudioPipe.format(true));
        if(!legacy) redirect(b);
        return b;
    }
    private AudioTrack.Builder outputBuilder() throws Exception {
        AudioAttributes.Builder attrs=new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION);
        AudioFormat stereo=new AudioFormat.Builder().setSampleRate(16000)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO).build();
        AudioTrack.Builder b=new AudioTrack.Builder()
                .setAudioAttributes(attrs.setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                .setAudioFormat(stereo)
                .setBufferSizeInBytes(Math.max(8*Link.FRAME,AudioTrack.getMinBufferSize(
                        16000,AudioFormat.CHANNEL_OUT_STEREO,AudioFormat.ENCODING_PCM_16BIT)));
        if(!legacy) {
            b.setContext(audioContext);
            redirect(b);
        }
        return b;
    }
    private AudioDeviceInfo rxDevice() throws IOException {
        for(AudioDeviceInfo d:manager.getDevices(AudioManager.GET_DEVICES_INPUTS))
            if(d.isSource() && d.getType()==AudioDeviceInfo.TYPE_TELEPHONY) return d;
        throw new IOException("Telefon hattı ses girişi bulunamadı (RX).");
    }
    private AudioDeviceInfo txDevice() throws IOException {
        for(AudioDeviceInfo d:manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS))
            if(d.isSink() && d.getType()==AudioDeviceInfo.TYPE_TELEPHONY) return d;
        throw new IOException("Telefon hattı ses çıkışı bulunamadı.");
    }
    static final class Uplink extends AudioPipe.Hardware {
        final int requiredMode;
        final boolean legacy;
        Uplink(boolean exclusive,boolean legacy) {
            requiredMode=exclusive ? AudioManager.MODE_CALL_REDIRECT : AudioManager.MODE_IN_CALL;
            this.legacy=legacy;
        }
        private final byte[] stereo=new byte[Link.FRAME*2];
        private int frames;
        private boolean routedToLine() {
            AudioDeviceInfo d=output.getRoutedDevice();
            return d!=null && d.isSink() && d.getType()==AudioDeviceInfo.TYPE_TELEPHONY;
        }
        private boolean routedFromLine() {
            AudioDeviceInfo d=input.getRoutedDevice();
            return d!=null && d.isSource() && d.getType()==AudioDeviceInfo.TYPE_TELEPHONY;
        }
        void confirmRoute() throws IOException {
            // No peer samples are sent or returned until both required routes
            // have been verified. Only silence is sent while selecting TX.
            for(int i=0;i<12;i++) {
                super.write(stereo);
                if(CallUiPolicy.routesVerified(legacy, !legacy || routedFromLine(), routedToLine())) {
                    android.util.Log.i("MirrorLineAudio",legacy?"legacy route RX+TX verified":"TX route verified");
                    return;
                }
                SystemClock.sleep(10);
            }
            String detail=legacy?"Android 12 ses yolu doğrulanamadı: RX="
                    +(routedFromLine()?"hazır":"yok")+", TX="+(routedToLine()?"hazır":"yok")
                    :"Telefon hattı çıkışı seçilemedi.";
            android.util.Log.w("MirrorLineAudio",detail);
            throw new IOException(detail);
        }
        @Override public void read(byte[] frame) throws IOException {
            if(legacy && !routedFromLine()) throw new IOException("Telefon hattı RX yolu değişti.");
            super.read(frame);
            if(legacy && !routedFromLine()) throw new IOException("Telefon hattı RX yolu değişti.");
        }
        @Override public void write(byte[] frame) throws IOException {
            if((legacy || frames++%8==0) && !routedToLine())
                throw new IOException("Telefon hattı ses yolu değişti.");
            Pcm.duplicateMono(frame,stereo);
            super.write(stereo);
        }
    }
    private synchronized void check() throws Exception {
        stage="Hizmet kimliği";
        if (audioContext==null) audioContext=ownAudioContext();
        boolean modern=audioContext.checkPermission("android.permission.CALL_AUDIO_INTERCEPTION",
                android.os.Process.myPid(),android.os.Process.myUid())==PackageManager.PERMISSION_GRANTED;
        boolean capture=audioContext.checkPermission("android.permission.CAPTURE_AUDIO_OUTPUT",
                android.os.Process.myPid(),android.os.Process.myUid())==PackageManager.PERMISSION_GRANTED;
        boolean legacyGranted=CallUiPolicy.legacySourceSupported(Build.VERSION.SDK_INT,capture);
        if(!modern && !legacyGranted) throw new IOException("Sistem Shizuku hizmetine görüşme sesi izni vermiyor.");
        stage="Ses hizmeti";
        if (manager==null) {
            // A standalone Shizuku service has no Application. AudioManager.setMode
            // reads its application context directly. Retain the already verified
            // process context for this service's lifetime, including for release.
            Context processContext=new ContextWrapper(audioContext) {
                @Override public Context getApplicationContext() { return this; }
            };
            manager=AudioManager.class.getConstructor(Context.class).newInstance(processContext);
        }
        stage="Hücresel destek";
        legacy=!modern;
        if(modern) {
            try {
                if (!Boolean.TRUE.equals(AudioManager.class.getMethod("isPstnCallAudioInterceptable").invoke(manager)))
                    throw new IOException("Sistem ses yönlendirmeyi desteklemiyor");
                AudioManager.class.getMethod("getCallDownlinkExtractionAudioRecord",AudioFormat.class);
                AudioManager.class.getMethod("getCallUplinkInjectionAudioTrack",AudioFormat.class);
                AudioManager.class.getField("CALL_REDIRECT_PSTN");
                AudioRecord.Builder.class.getMethod("setCallRedirectionMode",int.class);
                AudioTrack.Builder.class.getMethod("setCallRedirectionMode",int.class);
                AudioTrack.Builder.class.getMethod("setContext",Context.class);
            } catch(Exception | LinkageError e) {
                if(!legacyGranted) throw e;
                legacy=true;
            }
        }
        if(legacy) {
            // Android 12 legacy path is shared mode only. Presence of physical
            // telephony ports is checked here; actual routing is checked again
            // after the user-approved SIM call is answered.
            rxDevice();
        }
        stage="Giriş yapılandırması";
        inputBuilder();
        stage="Çıkış yapılandırması";
        txDevice();
        outputBuilder();
    }
    private synchronized void startCall(boolean exclusive) throws Exception {
        if (phone!=null) throw new IOException("Zaten bir görüşme açık");
        check();
        if (manager.getMode()!=AudioManager.MODE_IN_CALL)
            throw new IOException("Önce normal bir SIM görüşmesi başlat.");
        if(legacy && exclusive) throw new IOException("Android 12 yalnızca paylaşımlı ses yolu kullanabilir.");
        Uplink p=new Uplink(exclusive,legacy);
        try {
            stage="SIM telefonundaki yerel ses yolları";
            // Ask Android to release the cellular call's local RX/TX patches.
            // This request belongs to the short-lived Shizuku service. No global
            // stream volume, microphone mute or persistent setting is changed.
            if(exclusive) {
                if(audioContext.checkPermission("android.permission.MODIFY_PHONE_STATE",
                        android.os.Process.myPid(),android.os.Process.myUid())!=PackageManager.PERMISSION_GRANTED)
                    throw new IOException("Android özel görüşme yönlendirmesine izin vermiyor.");
                stage="Yönlendirme isteği";
                manager.setMode(AudioManager.MODE_CALL_REDIRECT);
                ownsMode=true;
                stage="Yönlendirme doğrulaması";
                for(int attempt=0;attempt<30 && !correctMode(p);attempt++) SystemClock.sleep(40);
                if(!correctMode(p))
                    throw new IOException("Cihaz yerel ses yollarını ayıramadı.");
            }
            stage="Gelen ses (RX)";
            p.input=inputBuilder().build();
            if(legacy && !p.input.setPreferredDevice(rxDevice()))
                throw new IOException("Telefon hattı girişi reddedildi (RX).");
            stage="Giden ses (TX)";
            p.output=outputBuilder().build();
            if(!p.output.setPreferredDevice(txDevice()))
                throw new IOException("Telefon hattı çıkış isteği reddedildi.");
            stage="Ses başlatma";
            p.begin();
            stage="Hat yönlendirmesi";
            p.confirmRoute();
            if(!correctMode(p))throw new IOException("Telefon hattının ses modu değişti.");
            lastRead=lastWrite=SystemClock.elapsedRealtime();
            phone=p;
            new Thread(() -> {
                try {
                    while (phone==p && correctMode(p)
                            && SystemClock.elapsedRealtime()-Math.min(lastRead,lastWrite)<3500)
                        SystemClock.sleep(120);
                } finally { stopCall(p); }
            },"call-guard").start();
        } catch (Exception | LinkageError e) {
            try { p.close(); } finally { releaseMode(); }
            throw e;
        }
    }
    private boolean correctMode(AudioPipe.Hardware p) {
        return p instanceof Uplink u && manager.getMode()==u.requiredMode;
    }
    private void releaseMode() {
        if(!ownsMode) return;
        ownsMode=false;
        try { manager.setMode(AudioManager.MODE_NORMAL); } catch(RuntimeException ignored) {}
    }
    private synchronized void stopCall(AudioPipe.Hardware p) {
        if (p==null || phone!=p) return;
        phone=null;
        try { p.close(); } finally { releaseMode(); }
    }
    @Override protected boolean onTransact(int op, Parcel req, Parcel res, int flags)
            throws RemoteException {
        if (op==DESTROY) {
            stopCall(phone);
            System.exit(0);
            return true;
        }
        if (op < CHECK || op > OPEN_SHARED) return super.onTransact(op,req,res,flags);
        if (Binder.getCallingUid()!=owner || android.os.Process.myUid()!=2000 || owner<10000)
            throw new SecurityException("Hizmet kimliği uyuşmuyor");
        req.enforceInterface(NAME);
        byte[] frame=null;
        String error=null;
        long identity=Binder.clearCallingIdentity();
        try {
            if (op==CHECK) check();
            else if (op==OPEN || op==OPEN_SHARED) startCall(op==OPEN);
            else if (op==CLOSE) stopCall(phone);
            else {
                AudioPipe.Hardware p=phone;
                if (p==null || !correctMode(p))
                    throw new IOException("Hücresel görüşme sona erdi");
                frame=new byte[Link.FRAME];
                if (op==READ) { p.read(frame); lastRead=SystemClock.elapsedRealtime(); }
                else { req.readByteArray(frame); p.write(frame); lastWrite=SystemClock.elapsedRealtime(); }
            }
        } catch (Exception | LinkageError e) {
            Throwable cause = e instanceof InvocationTargetException && e.getCause()!=null ? e.getCause() : e;
            if(op==CHECK || op==OPEN || op==OPEN_SHARED)
                android.util.Log.w("MirrorLineAudio","op="+op+" stage="+stage+" type="+cause.getClass().getSimpleName());
            error = cause instanceof IOException ? cause.getMessage()
                    : stage+" • "+cause.getClass().getSimpleName();
            if (error==null) error="Ses hizmeti yanıt vermedi";
        } finally { Binder.restoreCallingIdentity(identity); }
        res.writeNoException();
        res.writeString(error);
        if (error==null && op==READ) res.writeByteArray(frame);
        return true;
    }
}

package io.github.yildizib.mirrorline.voice;

import android.Manifest;
import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.media.*;
import android.net.Uri;
import android.os.*;
import android.provider.Settings;
import android.telephony.TelephonyManager;
import android.util.Log;
import io.flutter.plugin.common.MethodChannel;
import rikka.shizuku.Shizuku;
import java.util.*;

// UI, notification and telephony transitions are serialized on the main thread.
public final class Voice {
    private Voice() {}
    static final String MIC=Manifest.permission.RECORD_AUDIO;
    static final int ACTIVE=681031, INFO=681032;
    static final Handler main=new Handler(Looper.getMainLooper());
    static Context app;
    private static MethodChannel channel;
    private static String ringing;
    private static String activeName, caller;
    private static boolean foreground;
    public static void setForeground(boolean visible) {
        foreground=visible;
        if(visible && watching && authorized()) main.post(Voice::ready);
    }
    private static int ringNotice;
    private static long expiry;
    private static boolean requested;
    private static volatile Session current;
    private static volatile long generation;
    private static volatile boolean phoneRinging;
    static boolean isPhoneRinging(){return phoneRinging;}
    private static MethodChannel.Result permission;
    private static final int GRANT=6381;
    private static final int STARTUP=681033;
    private static boolean watching;
    private static final Runnable checkService=Voice::startupCheck;
    private static final Shizuku.OnBinderReceivedListener connected=() -> {
        if(watching) {
            main.removeCallbacks(checkService);
            main.postDelayed(checkService,1200);
        }
    };
    private static final Shizuku.OnBinderDeadListener disconnected=() -> {
        if(!watching)return;
        main.removeCallbacks(checkService);
        main.postDelayed(checkService,15000);
    };

    // Only the paired SIM phone with remote voice enabled needs Shizuku.
    // Let the official manager handle Android's trusted-network startup.
    public static boolean watchService(boolean enabled) {
        if(!sourceAvailable())return false;
        if(watching==enabled) {
            if(enabled && authorized())ready();
            return true;
        }
        watching=enabled;
        if(enabled) {
            main.postDelayed(checkService,75000);
            Shizuku.addBinderDeadListener(disconnected,main);
            Shizuku.addBinderReceivedListenerSticky(connected,main);
        } else {
            Shizuku.removeBinderReceivedListener(connected);
            Shizuku.removeBinderDeadListener(disconnected);
            ready();
        }
        return true;
    }
    private static void ready() {
        main.removeCallbacks(checkService);
        notices().cancel(STARTUP);
    }
    private static void startupCheck() {
        if(!watching || !visible())return;
        if(authorized()){ready();return;}
        try {
            channels();
            Intent manager=app.getPackageManager().getLaunchIntentForPackage("moe.shizuku.privileged.api");
            PendingIntent open=manager==null?home():PendingIntent.getActivity(app,STARTUP,manager,
                    PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
            String hint=Shizuku.pingBinder()?"Shizuku’da MirrorLine+ erişimini kontrol et."
                    :"Güvenilir Wi-Fi’a bağlan. Shizuku’da önce Başlat’ı dene. Yalnızca eşleşme silindiyse yeni kod al.";
            notices().notify(STARTUP,base("ml_voice").setAutoCancel(true)
                    .setContentTitle("MirrorLine+ • Görüşme sesi hazır değil")
                    .setStyle(new Notification.BigTextStyle().bigText(hint))
                    .setContentText(hint).setContentIntent(open).build());
        } catch(RuntimeException ignored) {}
    }

    public static void init(Context context,MethodChannel target) {
        app=context.getApplicationContext();
        channel=target;
    }
    // CallStyle, CallScreen and handset audio routing are available from Android 12.
    // Source audio is only attempted with the corresponding system permission.
    // CallService verifies the actual shell grant and both hardware routes.
    static boolean available() { return app!=null && CallUiPolicy.handsetSupported(Build.VERSION.SDK_INT); }
    private static boolean systemPermission(Context context,String name) {
        try {
            return "android".equals(context.getPackageManager().getPermissionInfo(name,0).packageName);
        } catch(PackageManager.NameNotFoundException | RuntimeException e) { return false; }
    }
    public static boolean sourcePlatformSupported(Context context) {
        return context!=null && CallUiPolicy.sourceVoiceSupported(Build.VERSION.SDK_INT,
                systemPermission(context,"android.permission.CALL_AUDIO_INTERCEPTION"),
                systemPermission(context,"android.permission.CAPTURE_AUDIO_OUTPUT"));
    }
    public static boolean legacySourcePlatform(Context context) {
        return context!=null && CallUiPolicy.legacySourceSupported(Build.VERSION.SDK_INT,
                systemPermission(context,"android.permission.CAPTURE_AUDIO_OUTPUT"));
    }
    private static boolean sourceAvailable() { return sourcePlatformSupported(app); }
    static boolean permitted(String p) {
        return available() && app.checkSelfPermission(p)==PackageManager.PERMISSION_GRANTED;
    }
    static boolean visible() {
        return available() && CallUiPolicy.notificationsAllowed(Build.VERSION.SDK_INT,
                notices().areNotificationsEnabled(),
                Build.VERSION.SDK_INT<33 || permitted(Manifest.permission.POST_NOTIFICATIONS));
    }
    public static boolean authorized() {
        try {
            return sourceAvailable() && Shizuku.pingBinder() && Shizuku.getUid()==2000
                    && Shizuku.checkSelfPermission()==PackageManager.PERMISSION_GRANTED;
        } catch (RuntimeException | LinkageError e) { return false; }
    }
    public static boolean sourceAudioPermissionGranted() {
        if(!authorized()) return false;
        try {
            boolean modern=Shizuku.checkRemotePermission("android.permission.CALL_AUDIO_INTERCEPTION")
                    ==PackageManager.PERMISSION_GRANTED;
            boolean capture=Shizuku.checkRemotePermission("android.permission.CAPTURE_AUDIO_OUTPUT")
                    ==PackageManager.PERMISSION_GRANTED;
            return CallUiPolicy.sourceVoiceSupported(Build.VERSION.SDK_INT,modern,capture);
        } catch(RuntimeException | LinkageError e) { return false; }
    }
    private static final Shizuku.OnRequestPermissionResultListener grants=(code, result) -> {
        if(code==GRANT) completePermission(result==PackageManager.PERMISSION_GRANTED);
    };
    private static void completePermission(boolean result) {
        if(permission==null) return;
        MethodChannel.Result pending=permission;
        permission=null;
        Shizuku.removeRequestPermissionResultListener(grants);
        boolean allowed=result && authorized();
        if(allowed && watching)ready();
        pending.success(allowed);
    }
    public static void authorize(MethodChannel.Result pending) {
        if(authorized()) {pending.success(true);return;}
        if(!sourceAvailable() || permission!=null || !Shizuku.pingBinder()) {pending.success(false);return;}
        permission=pending;
        Shizuku.addRequestPermissionResultListener(grants);
        try {
            Shizuku.requestPermission(GRANT);
            main.postDelayed(() -> {if(permission==pending)completePermission(false);},60000);
        } catch(RuntimeException e) {completePermission(false);}
    }
    static NotificationManager notices(){ return app.getSystemService(NotificationManager.class); }
    public static boolean openFullScreenSettings() {
        if(!available())return false;
        try {
            Intent i=Build.VERSION.SDK_INT>=34
                    ? new Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                            Uri.parse("package:"+app.getPackageName()))
                    : new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE,app.getPackageName());
            app.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
            return true;
        } catch(RuntimeException e){return false;}
    }
    private static Intent screen(String id,boolean pickUp) {
        return new Intent(app,CallScreen.class)
                .setAction(pickUp?"answer":"show")
                .setData(new Uri.Builder().scheme("mlvoice").authority("screen")
                        .appendPath(id).appendPath(pickUp?"answer":"show").build())
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK|Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra("call",id);
    }
    private static PendingIntent display(String id,boolean pickUp) {
        return PendingIntent.getActivity(app,0,screen(id,pickUp),
                PendingIntent.FLAG_IMMUTABLE|PendingIntent.FLAG_UPDATE_CURRENT);
    }
    static Session phone(String id) {
        Session s=current;
        return s!=null && !s.source && s.id.equals(id) && !s.closed.get()?s:null;
    }
    static String name(String id) {return id.equals(ringing)?caller:activeName;}
    static boolean answering(String id) {return id.equals(ringing)&&requested;}
    public static boolean openAnswer(String id) {
        if(!isPending(id)||requested||!permitted(MIC)||!visible()) return false;
        try {app.startActivity(screen(id,true));return true;}
        catch(RuntimeException e) {return answer(id);}
    }
    public static void ensureCallChannel(Context context) {
        NotificationManager manager=context.getSystemService(NotificationManager.class);
        if(manager.getNotificationChannel("ml_calls")==null) {
            NotificationChannel c=new NotificationChannel("ml_calls","Aramalar / Calls",
                    NotificationManager.IMPORTANCE_HIGH);
            c.setSound(Settings.System.DEFAULT_RINGTONE_URI,new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE).build());
            c.setLockscreenVisibility(Notification.VISIBILITY_PRIVATE);
            manager.createNotificationChannel(c);
        }
    }
    private static void channels() {
        ensureCallChannel(app);
        notices().createNotificationChannel(new NotificationChannel("ml_voice","Görüşme sesi",
                NotificationManager.IMPORTANCE_LOW));
    }
    private static Intent intent(String op,String id) {
        return new Intent(app,op.equals("answer")?HandsetService.class:VoiceAction.class)
                .setAction(op).setData(new Uri.Builder().scheme("mlvoice").authority("call")
                        .appendPath(id).appendPath(op).build()).putExtra("call",id);
    }
    private static PendingIntent action(String op,String id) {
        int flags=PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT;
        return op.equals("answer") ? display(id,true)
                : PendingIntent.getBroadcast(app,0,intent(op,id),flags);
    }
    private static PendingIntent home() {
        Intent i=app.getPackageManager().getLaunchIntentForPackage(app.getPackageName());
        return i==null? null:PendingIntent.getActivity(app,23,i,PendingIntent.FLAG_IMMUTABLE
                | PendingIntent.FLAG_UPDATE_CURRENT);
    }
    private static Notification.Builder base(String name) {
        return new Notification.Builder(app,name).setSmallIcon(android.R.drawable.sym_call_incoming)
                .setVisibility(Notification.VISIBILITY_PRIVATE).setOnlyAlertOnce(true)
                .setContentIntent(home());
    }
    public static boolean incoming(String id,String title,int nid) {
        if(!visible() || id.isEmpty() || id.length()>128) {
            Log.w("MirrorLine", "Incoming call UI unavailable: sdk="+Build.VERSION.SDK_INT
                    +", notifications="+(app!=null && notices().areNotificationsEnabled()));
            return false;
        }
        if(current!=null) return current.id.equals(id);
        try {
            boolean first=!id.equals(ringing);
            if(first) {
                clearRing();
                ringing=id;requested=false;ringNotice=nid;
                expiry=SystemClock.elapsedRealtime()+90000;
                main.postDelayed(() -> {if(id.equals(ringing) && SystemClock.elapsedRealtime()>=expiry) clearRing();},90100);
            }
            if(requested) return true;
            channels();
            caller=title.isEmpty()?"Gelen arama":title;
            Person person=new Person.Builder().setName(caller).setImportant(true).build();
            PendingIntent open=display(id,false);
            Notification.Builder builder=base("ml_calls").setCategory(Notification.CATEGORY_CALL)
                    .setContentIntent(open)
                    .setOngoing(true).setTimeoutAfter(Math.max(1,expiry-SystemClock.elapsedRealtime()))
                    .setStyle(Notification.CallStyle.forIncomingCall(person,
                            action("decline",id),action("answer",id)));
            boolean full=CallUiPolicy.fullScreenAllowed(Build.VERSION.SDK_INT,
                    Build.VERSION.SDK_INT<34 || notices().canUseFullScreenIntent());
            if(full) builder.setFullScreenIntent(open,true);
            if(first) {
                NotificationChannel calls=notices().getNotificationChannel("ml_calls");
                Log.i("MirrorLine", "Incoming call UI: sdk="+Build.VERSION.SDK_INT
                        +", fullScreenAllowed="+full+", channelImportance="
                        +(calls==null?-1:calls.getImportance()));
            }
            notices().notify(nid,builder.build());
            if(first && foreground) {
                try {app.startActivity(screen(id,false));}
                catch(RuntimeException e) {Log.w("MirrorLine","Visible call screen launch failed: "+e.getClass().getSimpleName());}
            }
            return true;
        } catch(RuntimeException e) {
            Log.w("MirrorLine","Incoming call notification failed: "+e.getClass().getSimpleName());
            return false;
        }
    }
    static void clearRing() {
        if(ringing!=null) notices().cancel(ringNotice);
        ringing=null;caller=null;requested=false;
    }
    static boolean isPending(String id) {
        return id!=null && id.equals(ringing) && SystemClock.elapsedRealtime()<expiry && current==null;
    }
    public static boolean answer(String id) {
        if(!isPending(id)||requested||!permitted(MIC)||!visible()) return false;
        try {
            requested=true;
            app.startForegroundService(intent("answer",id));
            return true;
        } catch(RuntimeException e) {requested=false;info("MirrorLine’ı açıp yeniden yanıtla.");return false;}
    }
    static void decline(String id) {
        if(!isPending(id)||requested) return;
        clearRing();
        channel.invokeMethod("onVoiceDecline",Collections.singletonMap("id",id));
    }
    static void handset(HandsetService service,String id) {
        if(!isPending(id)) {if(current==null)service.stopSelf();return;}
        Session s=new Session(id,service,generation);
        activeName=caller;
        current=s;
        clearRing();
        s.listen();
    }
    static void invite(Session s,String offer) {
        if(current!=s || s.closed.get())return;
        Map<String,String> data=new HashMap<>();
        data.put("id",s.id);data.put("offer",offer);
        channel.invokeMethod("onVoiceInvite",data);
    }
    public static boolean connect(String id,String offer,boolean sharedOnly,String controlPeer) {
        if(watching && !authorized()) {
            startupCheck();
            return false;
        }
        if(!sourceAvailable()||!phoneRinging||current!=null||!visible()
                ||!permitted(Manifest.permission.ANSWER_PHONE_CALLS)||!authorized()) {
            if(sourceAvailable()) info("Ses bağlantısı için Shizuku, telefon ve bildirim izinlerini kontrol et.");
            return false;
        }
        try {
            Link.Invitation target=Link.Invitation.parse(offer);
            Session s=new Session(id,null,generation);
            current=s;
            show(s,"Güvenli ses bağlantısı kuruluyor");
            s.connect(target,sharedOnly,controlPeer);
            return true;
        } catch(Exception e) {
            if(current!=null)current.stop("Ses bağlantısı kurulamadı.");
            return false;
        }
    }
    static boolean acceptDesktop(String id,javax.net.ssl.SSLSocket socket,javax.net.ssl.SSLSocket owner,boolean iphone) {
        if(!sourceAvailable()||!phoneRinging||current!=null||!visible()
                ||!permitted(Manifest.permission.ANSWER_PHONE_CALLS)||!authorized()) {
            if(watching && !authorized())startupCheck();
            return false;
        }
        Session s=new Session(id,null,generation);
        current=s;
        try {
            s.controlOwner=owner;
            show(s,(iphone?"iPhone":"Windows")+" ile ses bağlantısı kuruluyor");
            s.acceptDesktop(socket);
            return true;
        }catch(Exception e){s.stop("Ses bağlantısı kurulamadı.");return false;}
    }
    static boolean busyForDesktopSettings(){
        return phoneRinging || current!=null;
    }
    static void stopDesktop(javax.net.ssl.SSLSocket owner){
        Session s=current;
        if(owner!=null && s!=null && s.controlOwner==owner)s.stop(null);
    }
    static boolean stillRinging(Session s) {
        return current==s && !s.closed.get() && phoneRinging && s.generation==generation;
    }
    static boolean matches(Session s) {return current==s && !s.closed.get() && generation==s.generation;}
    public static void phoneState(String state) {
        if(!sourceAvailable()) return;
        phoneRinging=TelephonyManager.EXTRA_STATE_RINGING.equals(state);
        if(phoneRinging || TelephonyManager.EXTRA_STATE_IDLE.equals(state)) {
            generation++;
            if(current!=null && current.source) current.stop(null);
        }
    }
    public static void status(String id,String state) {
        if(!available()) return;
        if(id.equals(ringing)) clearRing();
        Session s=current;
        if(s==null || s.source || !s.id.equals(id) || state.equals("answered")) return;
        if(state.equals("ended")||state.equals("missed")||state.equals("rejected")) {s.stop(null);return;}
        if(s.live) return;
        s.stop(state.equals("disabled")?"SIM kartlı telefonda eşleşen cihaza ses aktarım izni ver."
                :state.equals("offline")?"MirrorLine+ bağlantısı yok.":"Ana telefon yanıtlamadı. Shizuku ve izinleri kontrol et.");
    }
    static Notification progress(String id,String text,boolean active,boolean handset) {
        channels();
        Notification.Builder b=base("ml_voice").setOngoing(true).setCategory(Notification.CATEGORY_CALL)
                .setContentTitle(active?"MirrorLine+ • Görüşme sesi açık":"MirrorLine+ • Arama")
                .setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
                .setContentText(text).setStyle(new Notification.BigTextStyle().bigText(text))
                .addAction(new Notification.Action.Builder(null,"Aktarımı durdur",action("stop",id)).build());
        if(handset) b.setContentIntent(display(id,false));
        if(handset && active) {
            Session s=phone(id);
            b.addAction(new Notification.Action.Builder(null,
                    s!=null && s.muted?"Mikrofonu aç":"Sessize al",action("mute",id)).build());
            b.addAction(new Notification.Action.Builder(null,"Aramayı bitir",action("end",id)).build());
        }
        return b.build();
    }
    static void refresh(Session s) {
        String status=s.source?(s.isDesktop()?"Ses bilgisayara aktarılıyor":"Ses eşleşen telefona aktarılıyor")
                :(s.muted?"Bu telefon sessizde":s.speakerActive()?"Hoparlör açık":"Ahize etkin");
        show(s,s.redirected?status:"SIM telefonunun mikrofonu ve ahizesi açık kalabilir. "+status);
    }
    static boolean mute(String id) {
        Session s=phone(id);
        if(s==null||!s.live||s.isEnding())return false;
        s.muted=!s.muted;
        refresh(s);
        return true;
    }
    static boolean loud(String id) {
        Session s=phone(id);
        if(s==null||s.isEnding()||!s.toggleSpeaker())return false;
        main.postDelayed(() -> refresh(s),350);
        return true;
    }
    static void show(Session s,String text) {
        if(current!=s||s.closed.get())return;
        notices().notify(ACTIVE, progress(s.id,text,s.live,!s.source));
    }
    static void info(String text) {
        try {
            if(!visible())return;
            channels();
            notices().notify(INFO,base("ml_voice").setContentTitle("MirrorLine+ • Arama")
                    .setAutoCancel(true).setStyle(new Notification.BigTextStyle().bigText(text))
                    .setContentText(text).build());
        } catch(RuntimeException ignored) {}
    }
    static void control(String id,boolean end) {
        Session s=current;
        if(s==null||!s.id.equals(id))return;
        if(end && !s.source && s.live)s.requestEnd();
        else s.stop(null);
    }
    static void serviceGone(HandsetService service) {
        if(current!=null && current.service==service)current.stop(null);
    }
    public static void reset() {
        if(!available())return;
        clearRing();
        if(current!=null)current.stop(null);
    }
    static void finished(Session s,String reason) {
        if(current!=s)return;
        current=null;activeName=null;
        if(s.source && channel!=null && phoneRinging)channel.invokeMethod("onVoiceClosed",Collections.singletonMap("id",s.id));
        if(s.service!=null) {
            s.service.stopForeground(Service.STOP_FOREGROUND_REMOVE);
            s.service.stopSelf();
        }
        notices().cancel(ACTIVE);
        if(reason!=null)info(reason);
    }
}

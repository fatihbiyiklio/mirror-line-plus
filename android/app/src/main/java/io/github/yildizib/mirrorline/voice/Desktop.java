package io.github.yildizib.mirrorline.voice;

import android.content.*;
import android.os.SystemClock;
import android.net.ConnectivityManager;
import io.flutter.plugin.common.MethodChannel;
import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.*;
import java.util.concurrent.*;
import javax.net.ssl.*;
import org.json.JSONObject;

// Independent secondary endpoint. This listener never replaces the handset socket.
// Device consent is scoped to the SIM phone's current pairing. No shared secrets
// are sent over an unpinned connection or included in the diagnostic stream.
public final class Desktop {
    private Desktop(){}
    static final int PORT=45679;
    static final int CALL=1,SMS=2,NOTES=4;
    private static final SecureRandom random=new SecureRandom();
    private static final Semaphore slots=new Semaphore(5);
    private static final ExecutorService writer=Executors.newSingleThreadExecutor();
    private static final ExecutorService setup=Executors.newSingleThreadExecutor();
    private static final ScheduledExecutorService timer=Executors.newSingleThreadScheduledExecutor();
    private static final ArrayDeque<String> inbox=new ArrayDeque<>();
    private static MethodChannel channel;
    private static Context app;
    private static SharedPreferences prefs;
    private static Wifi.Identity identity;
    private static String owner="", code="", failure="";
    private static int access,attempts,sequence;
    private static long expires,lease;
    private static DatagramSocket discovery;
    private static android.net.wifi.WifiManager.MulticastLock multicast;
    private static void log(String text){android.util.Log.i("MirrorLineDesk",text);}
    private static boolean opening;
    private static SSLServerSocket listener;
    private static SSLSocket control, waiting;
    private static String waitId="", waitTag="";
    private static String session="";
    private static final String CHARSET="0123456789ABCDEF";
    private static String hex(byte[] data) {
        StringBuilder result=new StringBuilder();
        for(byte b:data)result.append(CHARSET.charAt((b&255)>>4)).append(CHARSET.charAt(b&15));
        return result.toString();
    }
    private static byte[] digest(String text) throws Exception {
        return MessageDigest.getInstance("SHA-256").digest(text.getBytes(StandardCharsets.UTF_8));
    }
    private static boolean same(String a,String b){
        return MessageDigest.isEqual(a.getBytes(StandardCharsets.UTF_8),b.getBytes(StandardCharsets.UTF_8));
    }
    private static void close(Closeable socket) {
        if(socket!=null)try{socket.close();}catch(Exception ignored){}
    }
    public static synchronized void init(Context context,MethodChannel events){
        app=context;channel=events;
        prefs=context.getSharedPreferences("desktop_v1",Context.MODE_PRIVATE);
    }
    private static boolean paired(){
        return !owner.isEmpty() && owner.equals(prefs.getString("owner",""))
                && !prefs.getString("digest","").isEmpty();
    }
    private static boolean pending(){
        return !code.isEmpty() && attempts<5 && SystemClock.elapsedRealtime()<expires;
    }
    private static void clearSession(){
        if(control!=null)log("disconnected");
        session="";
        SSLSocket old=control, guest=waiting;
        control=waiting=null;
        waitId=waitTag="";
        Voice.main.post(Voice::stopDesktop);
        setup.execute(()->{close(guest);close(old);});
    }
    private static void stopListener() {
        if(discovery!=null)discovery.close();
        discovery=null;
        releaseMulticast();
        SSLServerSocket old=listener;
        listener=null;
        close(old);
    }
    public static synchronized void run(String binding) {
        if(!owner.equals(binding)){
            clearSession();stopListener();inbox.clear();
            owner=binding;code="";failure="";
            if(!owner.isEmpty() && !owner.equals(prefs.getString("owner","")))prefs.edit().clear().apply();
            access=paired()?prefs.getInt("access",0):0;
        }
        start();
    }
    public static synchronized void forget(){
        code="";access=0;failure="";
        prefs.edit().clear().apply();
        clearSession();stopListener();inbox.clear();
    }
    // Only an explicit action in the local Android settings can change grants.
    public static synchronized boolean setAccess(int mask){
        if(!paired()||mask<0||mask>7||waiting!=null||Voice.busyForDesktopSettings())return false;
        if(access==mask)return true;
        if(!prefs.edit().putInt("access",mask).commit())return false;
        access=mask;
        if((mask&SMS)==0)inbox.removeIf(body->body.startsWith("{\"type\":\"sms_"));
        if((mask&NOTES)==0)inbox.removeIf(body->body.startsWith("{\"type\":\"notification_"));
        // Reauthenticate with the existing pairing so older clients also
        // refresh their permissions. In-flight requests lose the old session.
        clearSession();
        log("access updated");
        return true;
    }
    public static synchronized void cancel(){
        if(paired())return;
        code="";access=0;stopListener();
    }
    private static void releaseMulticast(){
        if(multicast!=null&&multicast.isHeld())multicast.release();
        multicast=null;
    }
    private static void rotate(){
        StringBuilder result=new StringBuilder();
        for(int i=0;i<8;i++)result.append(Pairing.ALPHABET.charAt(random.nextInt(Pairing.ALPHABET.length())));
        code=result.toString();attempts=0;
        expires=SystemClock.elapsedRealtime()+60000;
    }
    public static synchronized boolean pair(int mask) {
        if(owner.isEmpty()||paired()||!code.isEmpty()||mask<1||mask>7)return false;
        access=mask;failure="";
        rotate();
        lease=SystemClock.elapsedRealtime()+9000;
        try{
            multicast=app.getSystemService(android.net.wifi.WifiManager.class).createMulticastLock("MirrorLine:pair");
            multicast.acquire();
        }catch(Exception ignored){}
        start();
        timer.schedule(Desktop::expire,3,TimeUnit.SECONDS);
        return true;
    }
    private static synchronized void expire(){
        if(code.isEmpty()||paired())return;
        if(SystemClock.elapsedRealtime()>=lease)cancel();
        else timer.schedule(Desktop::expire,3,TimeUnit.SECONDS);
    }
    public static synchronized Map<String,Object> status() {
        long now=SystemClock.elapsedRealtime();
        if(!code.isEmpty()&&!paired()){
            if(now>=lease)cancel();
            else{
                lease=now+9000;
                if(now>=expires)rotate();
            }
        }
        Map<String,Object> map=new HashMap<>();
        map.put("paired",paired());map.put("online",control!=null);
        map.put("active",!owner.isEmpty());map.put("access",access);
        map.put("error",failure);
        if(!code.isEmpty()){
            map.put("generating",true);
            map.put("left",Math.max(0,(expires-now+999)/1000));
            if(pending()&&identity!=null&&listener!=null)map.put("code",code);
            if(attempts>=5)map.put("error","Deneme sınırına ulaşıldı. Yeni kodu bekle.");
        }
        return map;
    }
    private static void start() {
        if(opening||listener!=null||owner.isEmpty()||(!pending()&&!paired()))return;
        opening=true;
        setup.execute(()->{
            SSLServerSocket server=null;
            try {
                Wifi.Identity keys=new Wifi.Identity("mirror-desktop-v1",false);
                server=(SSLServerSocket)keys.tls.getServerSocketFactory().createServerSocket();
                server.setEnabledProtocols(new String[]{"TLSv1.2"});
                server.setReuseAddress(true);
                server.bind(new InetSocketAddress("0.0.0.0",PORT),6);
                synchronized(Desktop.class) {
                    if(owner.isEmpty()||(!pending()&&!paired())){close(server);return;}
                    listener=server;identity=keys;failure="";
                }
                final SSLServerSocket bound=server;
                DatagramSocket udp=new DatagramSocket(Pairing.DISCOVERY);
                synchronized(Desktop.class){
                    if(listener!=server){udp.close();return;}
                    discovery=udp;
                }
                log("listener ready");
                new Thread(()->discover(udp),"ml-desktop-discovery").start();
                new Thread(()->listen(bound),"ml-desktop").start();
            } catch(Exception e){
                close(server);
                synchronized(Desktop.class){if(listener==server)stopListener();failure="Dinleyici açılamadı. Kodu iptal edip yeniden dene.";}
                log("setup failed "+e.getClass().getSimpleName());
            } finally {synchronized(Desktop.class){opening=false;}}
        });
    }
    // UDP advertises only a public certificate hash. Access always requires
    // J-PAKE or the authenticated reconnect credential inside pinned TLS.
    private static void discover(DatagramSocket udp){
        byte[] buf=new byte[96];
        while(!udp.isClosed()){
            try{
                DatagramPacket query=new DatagramPacket(buf,buf.length);
                udp.receive(query);
                InetAddress peer=query.getAddress();
                if(!(peer instanceof Inet4Address)||!peer.isSiteLocalAddress())continue;
                String request=new String(buf,0,query.getLength(),StandardCharsets.US_ASCII);
                if(!request.matches("MLD1 [PR] [0-9A-F]{32}"))continue;
                String pin;
                synchronized(Desktop.class){
                    if(discovery!=udp||identity==null||!(request.charAt(5)=='P'?pending():paired()))continue;
                    pin=hex(identity.pin);
                }
                ConnectivityManager cm=app.getSystemService(ConnectivityManager.class);
                if(Hotspot.local(cm,peer)==null&&!new Wifi(app).sameLan(peer))continue;
                byte[] data=(request+" "+pin).getBytes(StandardCharsets.US_ASCII);
                udp.send(new DatagramPacket(data,data.length,peer,query.getPort()));
            }catch(Exception ignored){}
        }
    }
    private static boolean local(SSLSocket s){
        InetAddress local=s.getLocalAddress(),peer=s.getInetAddress();
        if(!(peer instanceof Inet4Address)||!peer.isSiteLocalAddress()||local.equals(peer))return false;
        ConnectivityManager cm=app.getSystemService(ConnectivityManager.class);
        if(local.equals(Hotspot.local(cm,peer)))return true;
        try{Wifi wifi=new Wifi(app);return local.equals(wifi.local)&&wifi.sameLan(peer);}
        catch(Exception e){return false;}
    }
    private static void listen(SSLServerSocket server){
        try{
            while(!server.isClosed()){
                SSLSocket s=(SSLSocket)server.accept();
                if(!slots.tryAcquire()){close(s);continue;}
                new Thread(()->{
                    try{if(local(s))serve(server,s);else close(s);}
                    catch(Exception e){log("closed "+e.getClass().getSimpleName());close(s);}
                    finally{slots.release();}
                },"ml-desktop-client").start();
            }
        }catch(IOException ignored){}
        finally{
            close(server);
            synchronized(Desktop.class){
                if(listener==server){stopListener();start();}
            }
        }
    }
    private static JSONObject read(DataInputStream in) throws Exception{
        int size=in.readInt();
        if(size<2||size>32768)throw new IOException();
        byte[] buf=new byte[size];in.readFully(buf);
        return new JSONObject(new String(buf,StandardCharsets.UTF_8));
    }
    private static void write(SSLSocket s,String body)throws IOException{
        DataOutputStream out=new DataOutputStream(s.getOutputStream());
        byte[] b=body.getBytes(StandardCharsets.UTF_8);
        out.writeInt(b.length);out.write(b);out.flush();
    }
    private static void enqueue(SSLSocket s,String body){
        writer.execute(()->{
            synchronized(Desktop.class){if(s!=control)return;}
            try{write(s,body);}catch(Exception e){close(s);}
        });
    }
    private static int category(String type){
        if(type.startsWith("call_")||type.equals("answer")||type.equals("reject"))return CALL;
        if(type.startsWith("sms_")||type.equals("sms"))return SMS;
        if(type.startsWith("notification_")||type.equals("reply"))return NOTES;
        return 0;
    }
    public static synchronized boolean send(String type,String payload){
        if(!paired()||(category(type)&access)==0||payload.length()>64000)return false;
        if(type.equals("notification_mirrored")||type.endsWith("_delete"))
            log(type+(control==null?" offline":" forwarded"));
        if(type.equals("call_status")&&waiting!=null){
            try{
                if(waitId.equals(new JSONObject(payload).optString("id"))){
                    final SSLSocket abandoned=waiting;
                    waiting=null;
                    setup.execute(()->close(abandoned));
                }
            }catch(Exception ignored){}
        }
        String body="{\"type\":\""+type+"\",\"data\":"+payload+"}";
        if(type.endsWith("_delete")){
            // A phone restart must not resurrect copies deleted while the
            // computer was offline. Only identifiers are retained until ack.
            try{
                String receipt=UUID.randomUUID().toString();
                body=new JSONObject().put("type",type).put("receipt",receipt)
                    .put("data",new JSONObject().put("ids",new JSONObject(payload).getJSONArray("ids"))).toString();
                prefs.edit().putString("receipt."+receipt,body).apply();
            }catch(Exception malformed){return false;}
        }
        if(control!=null){enqueue(control,body);return true;}
        // No replay of call invitations or live actions. Bound SMS catch-up
        // to this pairing, in memory only, for short Wi-Fi interruptions.
        if(type.equals("sms_incoming")||type.equals("sms_copy")||type.endsWith("_delete")){
            if(inbox.size()==100)inbox.removeFirst();
            inbox.addLast(body);
        }
        return false;
    }

    private static String phoneName(){
        try{
            String name=android.provider.Settings.Global.getString(app.getContentResolver(),"device_name");
            if(name!=null&&!name.trim().isEmpty())return name.trim();
        }catch(Exception ignored){}
        return android.os.Build.MODEL;
    }
    private static void replayDeletes(SSLSocket client){
        for(Map.Entry<String,?> saved:prefs.getAll().entrySet()){
            if(!saved.getKey().startsWith("receipt.")||!(saved.getValue() instanceof String))continue;
            String body=(String)saved.getValue();
            try{
                if((category(new JSONObject(body).optString("type"))&access)!=0)enqueue(client,body);
            }catch(Exception ignored){}
        }
    }
    // Apply backpressure to history traffic. Live calls use the same writer,
    // but never have to wait behind an entire export of past events.
    public static void history(String sid,String kind,String payload,MethodChannel.Result result){
        boolean end=kind.equals("history_done")||kind.equals("history_failed");
        if(!end&&!Arrays.asList("sms_history","call_history","notification_history").contains(kind)){
            result.success(false);return;
        }
        writer.execute(()->{
            SSLSocket client;
            synchronized(Desktop.class){
                client=current(sid)&&(end||(category(kind)&access)!=0)?control:null;
            }
            boolean sent=false;
            if(client!=null)try{
                String body="{\"type\":\""+kind+"\",\"data\":"+payload+"}";
                byte[] bytes=body.getBytes(StandardCharsets.UTF_8);
                if(bytes.length<=250000)write(client,body);
                else{
                    for(int offset=0;offset<bytes.length;offset+=96000){
                        int length=Math.min(96000,bytes.length-offset);
                        String part=android.util.Base64.encodeToString(bytes,offset,length,android.util.Base64.NO_WRAP);
                        write(client,"{\"type\":\"history_fragment\",\"last\":"+(offset+length==bytes.length)+",\"part\":\""+part+"\"}");
                    }
                }
                sent=true;
                if(end)log(kind);
            }catch(Exception e){close(client);}
            final boolean ok=sent;
            Voice.main.post(()->result.success(ok));
        });
    }
    private static void event(JSONObject data,String sid){
        Map<String,String> args=new HashMap<>();
        for(String key:new String[]{"op","id","address","text","packageName","target","tag","access"})
            args.put(key,data.optString(key,""));
        args.put("sid",sid);
        Voice.main.post(()->{
            synchronized(Desktop.class){if(!sid.equals(session)||control==null)return;}
            channel.invokeMethod("onDesktop",args);
        });
    }
    public static synchronized boolean current(String sid) {
        return control!=null&&!sid.isEmpty()&&session.equals(sid);
    }
    public static synchronized boolean accept(String sid,String id,String tag){
        if(!current(sid)||waiting==null||!waitId.equals(id)||!waitTag.equals(tag))return false;
        SSLSocket s=waiting;waiting=null;
        if(Voice.acceptDesktop(id,s))return true;
        setup.execute(()->close(s));
        return false;
    }
    private static void serve(SSLServerSocket server,SSLSocket s)throws Exception{
        boolean handed=false;
        try{
            s.setSoTimeout(7000);s.setTcpNoDelay(true);
            s.startHandshake();
            DataInputStream in=new DataInputStream(s.getInputStream());
            JSONObject first=read(in);
            String op=first.optString("op"), challenge="";
            if(op.equals("pair")){
                String leaf;
                synchronized(Desktop.class){
                    if(listener!=server||!pending()||paired())return;
                    challenge=code;attempts++;leaf=hex(identity.pin);
                }
                Pairing.verify(s,true,challenge,leaf);
                first=read(in);
                if(!"enrol".equals(first.optString("op")))return;
            }
            String token=first.optString("token");
            if(!token.matches("[0-9A-F]{64}"))return;
            String hash=hex(digest(token)),sid;
            synchronized(Desktop.class){
                if(listener!=server||owner.isEmpty())return;
                if(op.equals("pair")){
                    long now=SystemClock.elapsedRealtime();
                    if(paired()||now>=expires||now>=lease||!same(code,challenge))return;
                    code="";releaseMulticast();
                    prefs.edit().putString("owner",owner).putString("digest",hash)
                         .putInt("access",access).apply();
                }
                if(!paired()||!same(hash,prefs.getString("digest","")))return;
                if(op.equals("answer")){
                    String id=first.optString("id");
                    if((access&CALL)==0||control==null||waiting!=null||id.isEmpty()
                        ||!s.getInetAddress().equals(control.getInetAddress()))return;
                    log("voice request");waiting=s;waitId=id;waitTag=UUID.randomUUID().toString();
                    first.put("tag",waitTag);handed=true;
                    timer.schedule(()->{
                        synchronized(Desktop.class){if(waiting!=s)return;waiting=null;}
                        close(s);
                    },6500,TimeUnit.MILLISECONDS);
                    event(first,session);return;
                }
                if(!op.equals("open")&&!op.equals("pair"))return;
                if(control!=null)clearSession();
                log("authenticated");control=s;sid=session=Integer.toString(++sequence);
                boolean sync=first.optInt("history")==1;
                enqueue(s,new JSONObject().put("type","ready").put("access",access)
                        .put("phoneName",phoneName()).put("history",1).toString());
                if(sync){
                    inbox.clear();
                    replayDeletes(s);
                    event(new JSONObject().put("op","history").put("id","snapshot").put("access",access),sid);
                    log("history requested");
                }
                while(!inbox.isEmpty()){
                    String queued=inbox.removeFirst();
                    if((category(new JSONObject(queued).optString("type"))&access)!=0)enqueue(s,queued);
                }
            }
            s.setSoTimeout(45000);
            while(true){
                JSONObject request=read(in);
                synchronized(Desktop.class){
                    if(control!=s)return;
                    String action=request.optString("op");
                    if("ping".equals(action)){enqueue(s,"{\"type\":\"pong\"}");continue;}
                    if("received".equals(action)){
                        String key=request.optString("receipt","");
                        if(key.matches("[0-9a-f-]{36}"))prefs.edit().remove("receipt."+key).apply();
                        continue;
                    }
                    if((access&category(action))==0||!Arrays.asList("sms","reply","reject").contains(action))return;
                    event(request,sid);
                }
            }
        }finally{
            synchronized(Desktop.class){if(control==s)clearSession();}
            if(!handed)close(s);
        }
    }
}

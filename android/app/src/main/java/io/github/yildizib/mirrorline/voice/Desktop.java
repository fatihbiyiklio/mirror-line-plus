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

/** Windows and iPhone keep independent grants, sessions and TLS identities.
 * A session id routes replies only to the endpoint that made the request. */
public final class Desktop {
    private Desktop(){}
    private static final Endpoint windows=new Endpoint(false,45679);
    public static final Endpoint ios=new Endpoint(true,45680);
    public static void init(Context app,MethodChannel events){
        windows.init(app,events);ios.init(app,events);
    }
    public static Endpoint forSession(String sid){return sid.startsWith("i")?ios:windows;}
    public static void run(String binding){windows.run(binding);}
    public static Map<String,Object> status(){return windows.status();}
    public static void cancel(){windows.cancel();}
    public static boolean pair(int mask){return windows.pair(mask);}
    public static boolean setAccess(int mask){return windows.setAccess(mask);}
    public static void forget(){windows.forget();}
    public static boolean current(String sid){return forSession(sid).current(sid);}
    public static boolean accept(String sid,String id,String tag){return forSession(sid).accept(sid,id,tag);}
    public static void history(String sid,String kind,String data,MethodChannel.Result result){
        forSession(sid).history(sid,kind,data,result);
    }
    public static boolean send(String type,String payload){
        boolean sent=windows.send(type,payload);
        return ios.send(type,payload)||sent;
    }
    public static final class Endpoint {
    private final boolean iphone;
    private final int port;
    private final PhoneDiscovery bonjour=new PhoneDiscovery();
    private String candidate="",approved="";
    private final WakeGatt wake=new WakeGatt();
    private final WakeEvents alerts=new WakeEvents();
    private JSONObject latestCall;
    private void syncWake(){
        if(!iphone)return;
        String saved=prefs.getString("wakeKey","");
        byte[] key=paired()&&access!=0&&prefs.getBoolean("wake",false)&&!saved.isEmpty()
            ?android.util.Base64.decode(saved,android.util.Base64.NO_WRAP):null;
        wake.configure(app,key);
    }
    public synchronized boolean setWake(boolean enabled){
        if(!iphone||!paired()||(enabled&&(access==0||prefs.getString("wakeKey","").isEmpty())))return false;
        prefs.edit().putBoolean("wake",enabled).apply();
        if(!enabled)alerts.disable();
        syncWake();
        return true;
    }
    public synchronized boolean testWake(){
        if(!iphone||!paired()||!wake.ready||access==0||!prefs.getBoolean("wake",false))return false;
        pulse("test","",7);return true;
    }
    private void pulse(String kind,String id,int grant){
        if(!wake.ready||!prefs.getBoolean("wake",false))return;
        byte[] nonce=WakeGatt.nonce();
        alerts.offer(hex(nonce),kind,id,grant,SystemClock.elapsedRealtime());
        wake.pulse(nonce);
    }
    private void track(String type,String raw){
        try{
            JSONObject data=new JSONObject(raw);
            String id=data.optString("id");
            if(type.endsWith("_delete")){
                org.json.JSONArray ids=data.getJSONArray("ids");
                for(int i=0;i<ids.length();i++)alerts.deleted(ids.getString(i));
            }else if(!id.isEmpty()){
                switch(type){
                    case "call_incoming":
                        alerts.ring(id,SystemClock.elapsedRealtime());latestCall=data;
                        pulse("call",id,CALL);break;
                    case "call_info":
                        if(latestCall!=null&&id.equals(latestCall.optString("id"))){
                            for(String field:new String[]{"number","contact_name"})
                                if(data.has(field))latestCall.put(field,data.getString(field));
                        }break;
                    case "call_status":
                        alerts.end(id);
                        if(latestCall!=null&&id.equals(latestCall.optString("id")))latestCall=null;
                        pulse("end",id,CALL);break;
                    case "sms_incoming":pulse("sms",id,SMS);break;
                    case "notification_mirrored":pulse("note",id,NOTES);break;
                }
            }
        }catch(Exception ignored){}
    }
    // A BLE signal never authorizes an action. Re-check the live state inside
    // the authenticated TLS session, including when iOS resumes a stale socket.
    private void checkWake(SSLSocket socket,JSONObject req)throws Exception{
        String signal=req.optString("signal");
        String kind="",id="";
        if(req.optString("op").equals("checkRing")){
            id=req.optString("id");
            if((access&CALL)!=0&&alerts.ringing(id,SystemClock.elapsedRealtime(),Voice.isPhoneRinging()))kind="call";
        }else if(prefs.getBoolean("wake",false)){
            WakeEvents.Event e=alerts.take(signal,access,SystemClock.elapsedRealtime(),Voice.isPhoneRinging());
            if(e!=null){kind=e.kind;id=e.id;}
        }
        JSONObject answer=new JSONObject().put("type","wake_result").put("signal",signal)
            .put("kind",kind).put("id",id);
        if(kind.equals("call")&&latestCall!=null&&id.equals(latestCall.optString("id")))
            answer.put("call",latestCall);
        enqueue(socket,answer.toString());
    }
    private Endpoint(boolean iphone,int port){this.iphone=iphone;this.port=port;}
    public synchronized boolean voiceEnabled(){return paired()&&(access&CALL)!=0;}
    final int CALL=1,SMS=2,NOTES=4;
    private final SecureRandom random=new SecureRandom();
    private final Semaphore slots=new Semaphore(5);
    private final ExecutorService writer=Executors.newSingleThreadExecutor();
    private final ExecutorService setup=Executors.newSingleThreadExecutor();
    private final ScheduledExecutorService timer=Executors.newSingleThreadScheduledExecutor();
    private final ArrayDeque<String> inbox=new ArrayDeque<>();
    private MethodChannel channel;
    private Context app;
    private SharedPreferences prefs;
    private Wifi.Identity identity;
    private String owner="", code="", failure="";
    private int access,attempts,sequence;
    private long expires,lease;
    private DatagramSocket discovery;
    private android.net.wifi.WifiManager.MulticastLock multicast;
    private void log(String text){android.util.Log.i("MirrorLineDesk",text);}
    private boolean opening;
    private SSLServerSocket listener;
    private SSLSocket control, waiting;
    private String waitId="", waitTag="";
    private String session="";
    private final String CHARSET="0123456789ABCDEF";
    private String hex(byte[] data) {
        StringBuilder result=new StringBuilder();
        for(byte b:data)result.append(CHARSET.charAt((b&255)>>4)).append(CHARSET.charAt(b&15));
        return result.toString();
    }
    private byte[] digest(String text) throws Exception {
        return MessageDigest.getInstance("SHA-256").digest(text.getBytes(StandardCharsets.UTF_8));
    }
    private boolean same(String a,String b){
        return MessageDigest.isEqual(a.getBytes(StandardCharsets.UTF_8),b.getBytes(StandardCharsets.UTF_8));
    }
    private void close(Closeable socket) {
        if(socket!=null)try{socket.close();}catch(Exception ignored){}
    }
    public synchronized void init(Context context,MethodChannel events){
        app=context;channel=events;
        prefs=context.getSharedPreferences(iphone ? "iphone_v1" : "desktop_v1",Context.MODE_PRIVATE);
    }
    private boolean paired(){
        return !owner.isEmpty() && owner.equals(prefs.getString("owner",""))
                && !prefs.getString("digest","").isEmpty();
    }
    private boolean pending(){
        return !code.isEmpty() && attempts<5 && SystemClock.elapsedRealtime()<expires;
    }
    private void connectionChanged(){
        if(iphone)Voice.main.post(()->{
            synchronized(this){
                channel.invokeMethod("onIphoneLink",Collections.singletonMap("online",control!=null));
            }
        });
    }
    private void clearSession(){
        if(control!=null)log("disconnected");
        session="";
        SSLSocket old=control, guest=waiting;
        control=waiting=null;
        if(old!=null)connectionChanged();
        waitId=waitTag="";
        Voice.main.post(()->Voice.stopDesktop(old));
        setup.execute(()->{close(guest);close(old);});
    }
    private void stopListener() {
        if(iphone) bonjour.stop();
        if(discovery!=null)discovery.close();
        discovery=null;
        releaseMulticast();
        SSLServerSocket old=listener;
        listener=null;
        close(old);
    }
    public synchronized void run(String binding) {
        if(!owner.equals(binding)){
            clearSession();stopListener();inbox.clear();
            owner=binding;code="";failure="";
            if(!owner.isEmpty() && !owner.equals(prefs.getString("owner","")))prefs.edit().clear().apply();
            access=paired()?prefs.getInt("access",0):0;
            alerts.clear();latestCall=null;syncWake();
        }
        start();
    }
    public synchronized void forget(){
        code="";access=0;failure="";
        prefs.edit().clear().apply();
        alerts.clear();latestCall=null;syncWake();
        clearSession();stopListener();inbox.clear();
    }
    // Only an explicit action in the local Android settings can change grants.
    public synchronized boolean setAccess(int mask){
        if(!paired()||mask<0||mask>7||waiting!=null||Voice.busyForDesktopSettings())return false;
        if(access==mask)return true;
        if(!prefs.edit().putInt("access",mask).commit())return false;
        access=mask;
        alerts.clear();latestCall=null;syncWake();
        if((mask&SMS)==0)inbox.removeIf(body->body.startsWith("{\"type\":\"sms_"));
        if((mask&NOTES)==0)inbox.removeIf(body->body.startsWith("{\"type\":\"notification_"));
        // Reauthenticate with the existing pairing so older clients also
        // refresh their permissions. In-flight requests lose the old session.
        clearSession();
        log("access updated");
        return true;
    }
    public synchronized void cancel(){
        if(paired())return;
        code="";access=0;candidate="";approved="";notifyAll();stopListener();
    }
    private void releaseMulticast(){
        if(multicast!=null&&multicast.isHeld())multicast.release();
        multicast=null;
    }
    private void rotate(){
        candidate=""; approved=""; notifyAll();
        if(iphone){
            byte[] nonce=new byte[32];
            random.nextBytes(nonce);
            code=hex(nonce);attempts=0;
            expires=SystemClock.elapsedRealtime()+60000;
            return;
        }
        StringBuilder result=new StringBuilder();
        for(int i=0;i<8;i++)result.append(Pairing.ALPHABET.charAt(random.nextInt(Pairing.ALPHABET.length())));
        code=result.toString();attempts=0;
        expires=SystemClock.elapsedRealtime()+60000;
    }
    public synchronized boolean pair(int mask) {
        if(owner.isEmpty()||paired()||!code.isEmpty()||mask<1||mask>7)return false;
        access=mask;failure="";
        rotate();
        lease=SystemClock.elapsedRealtime()+9000;
        try{
            multicast=app.getSystemService(android.net.wifi.WifiManager.class).createMulticastLock("MirrorLine:pair");
            multicast.acquire();
        }catch(Exception ignored){}
        start();
        timer.schedule(this::expire,3,TimeUnit.SECONDS);
        return true;
    }
    private synchronized void expire(){
        if(code.isEmpty()||paired())return;
        if(SystemClock.elapsedRealtime()>=lease)cancel();
        else timer.schedule(this::expire,3,TimeUnit.SECONDS);
    }
    public synchronized Map<String,Object> status() {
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
        if(iphone){
            map.put("wake",prefs.getBoolean("wake",false));
            map.put("wakeReady",wake.ready);
            map.put("wakeState",wake.state);
            map.put("wakeCapable",!prefs.getString("wakeKey","").isEmpty());
        }
        if(!code.isEmpty()){
            map.put("generating",true);
            map.put("left",Math.max(0,(expires-now+999)/1000));
            if((pending()||!candidate.isEmpty())&&identity!=null&&listener!=null){
                if(iphone){
                    if(!candidate.isEmpty())map.put("verify",candidate.substring(0,6));
                    else try {
                        List<String> hosts=new ArrayList<>();
                        InetAddress ap=Hotspot.local(app.getSystemService(ConnectivityManager.class),null);
                        if(ap!=null)hosts.add(ap.getHostAddress());
                        try{
                            InetAddress lan=new Wifi(app).local;
                            if(lan instanceof Inet4Address && lan.isSiteLocalAddress())hosts.add(lan.getHostAddress());
                        }catch(Exception ignored){}
                        if(hosts.isEmpty())map.put("error","Wi-Fi veya mobil erişim noktasını aç.");
                        else map.put("qr",new JSONObject().put("ml",1).put("hosts",new org.json.JSONArray(hosts))
                            .put("pin",hex(identity.pin)).put("nonce",code).toString());
                    }catch(Exception e){map.put("error","QR hazırlanamadı.");}
                }else map.put("code",code);
            }
            if(attempts>=5&&candidate.isEmpty())map.put("error","Deneme sınırına ulaşıldı. Yeni kodu bekle.");
        }
        return map;
    }
    public synchronized boolean approve(String proof){
        if(!iphone||code.isEmpty()||SystemClock.elapsedRealtime()>=expires||candidate.isEmpty()||!candidate.substring(0,6).equals(proof))return false;
        approved=candidate;
        notifyAll();
        return true;
    }
    private void start() {
        if(opening||listener!=null||owner.isEmpty()||(!pending()&&!paired()))return;
        opening=true;
        setup.execute(()->{
            SSLServerSocket server=null;
            try {
                Wifi.Identity keys=new Wifi.Identity(iphone?"mirror-iphone-v1":"mirror-desktop-v1",false);
                server=(SSLServerSocket)keys.tls.getServerSocketFactory().createServerSocket();
                server.setEnabledProtocols(new String[]{"TLSv1.2"});
                server.setReuseAddress(true);
                server.bind(new InetSocketAddress("0.0.0.0",port),6);
                synchronized(this) {
                    if(owner.isEmpty()||(!pending()&&!paired())){close(server);return;}
                    listener=server;identity=keys;failure="";
                }
                final SSLServerSocket bound=server;
                if(iphone){
                    synchronized(this){if(listener!=server)return;bonjour.start(app,port);}
                    new Thread(()->listen(bound),"ml-iphone").start();
                    return;
                }
                DatagramSocket udp=new DatagramSocket(Pairing.DISCOVERY);
                synchronized(this){
                    if(listener!=server){udp.close();return;}
                    discovery=udp;
                }
                log("listener ready");
                new Thread(()->discover(udp),"ml-desktop-discovery").start();
                new Thread(()->listen(bound),"ml-desktop").start();
            } catch(Exception e){
                close(server);
                synchronized(this){if(listener==server)stopListener();failure="Dinleyici açılamadı. Kodu iptal edip yeniden dene.";}
                log("setup failed "+e.getClass().getSimpleName());
            } finally {synchronized(this){opening=false;}}
        });
    }
    // UDP advertises only a public certificate hash. Access always requires
    // J-PAKE or the authenticated reconnect credential inside pinned TLS.
    private void discover(DatagramSocket udp){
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
                synchronized(this){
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
    private boolean local(SSLSocket s){
        InetAddress local=s.getLocalAddress(),peer=s.getInetAddress();
        if(!(peer instanceof Inet4Address)||!peer.isSiteLocalAddress()||local.equals(peer))return false;
        ConnectivityManager cm=app.getSystemService(ConnectivityManager.class);
        if(local.equals(Hotspot.local(cm,peer)))return true;
        try{Wifi wifi=new Wifi(app);return local.equals(wifi.local)&&wifi.sameLan(peer);}
        catch(Exception e){return false;}
    }
    private void listen(SSLServerSocket server){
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
            synchronized(this){
                if(listener==server){stopListener();start();}
            }
        }
    }
    private JSONObject read(DataInputStream in) throws Exception{
        int size=in.readInt();
        if(size<2||size>32768)throw new IOException();
        byte[] buf=new byte[size];in.readFully(buf);
        return new JSONObject(new String(buf,StandardCharsets.UTF_8));
    }
    private void write(SSLSocket s,String body)throws IOException{
        DataOutputStream out=new DataOutputStream(s.getOutputStream());
        byte[] b=body.getBytes(StandardCharsets.UTF_8);
        out.writeInt(b.length);out.write(b);out.flush();
    }
    private void enqueue(SSLSocket s,String body){
        writer.execute(()->{
            synchronized(this){if(s!=control)return;}
            try{write(s,body);}catch(Exception e){close(s);}
        });
    }
    private int category(String type){
        if(type.startsWith("call_")||type.equals("answer")||type.equals("reject"))return CALL;
        if(type.startsWith("sms_")||type.equals("sms"))return SMS;
        if(type.startsWith("notification_")||type.equals("reply"))return NOTES;
        return 0;
    }
    public synchronized boolean send(String type,String payload){
        if(!paired()||(category(type)&access)==0||payload.length()>64000)return false;
        if(iphone)track(type,payload);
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

    private String phoneName(){
        try{
            String name=android.provider.Settings.Global.getString(app.getContentResolver(),"device_name");
            if(name!=null&&!name.trim().isEmpty())return name.trim();
        }catch(Exception ignored){}
        return android.os.Build.MODEL;
    }
    private void replayDeletes(SSLSocket client){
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
    public void history(String sid,String kind,String payload,MethodChannel.Result result){
        boolean end=kind.equals("history_done")||kind.equals("history_failed");
        if(!end&&!Arrays.asList("sms_history","call_history","notification_history").contains(kind)){
            result.success(false);return;
        }
        writer.execute(()->{
            SSLSocket client;
            synchronized(this){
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
    private void event(JSONObject data,String sid){
        Map<String,String> args=new HashMap<>();
        for(String key:new String[]{"op","id","address","text","packageName","target","tag","access"})
            args.put(key,data.optString(key,""));
        args.put("sid",sid);
        Voice.main.post(()->{
            synchronized(this){if(!sid.equals(session)||control==null)return;}
            channel.invokeMethod("onDesktop",args);
        });
    }
    public synchronized boolean current(String sid) {
        return control!=null&&!sid.isEmpty()&&session.equals(sid);
    }
    public synchronized boolean accept(String sid,String id,String tag){
        if(!current(sid)||waiting==null||!waitId.equals(id)||!waitTag.equals(tag))return false;
        SSLSocket s=waiting;waiting=null;
        if(Voice.acceptDesktop(id,s,control,iphone))return true;
        setup.execute(()->close(s));
        return false;
    }
    private void serve(SSLServerSocket server,SSLSocket s)throws Exception{
        boolean handed=false;
        try{
            s.setSoTimeout(7000);s.setTcpNoDelay(true);
            s.startHandshake();
            DataInputStream in=new DataInputStream(s.getInputStream());
            JSONObject first=read(in);
            String op=first.optString("op"), challenge="";
            if(op.equals("pair")){
                String leaf;
                synchronized(this){
                    if(listener!=server||!pending()||paired())return;
                    challenge=code;attempts++;leaf=hex(identity.pin);
                }
                if(iphone){
                    if(!same(challenge,first.optString("nonce")))return;
                }else{
                    Pairing.verify(s,true,challenge,leaf);
                    first=read(in);
                    if(!"enrol".equals(first.optString("op")))return;
                }
            }
            String token=first.optString("token");
            if(!token.matches("[0-9A-F]{64}"))return;
            String hash=hex(digest(token)),sid;
            synchronized(this){
                if(listener!=server||owner.isEmpty())return;
                if(op.equals("pair")){
                    if(iphone){
                        if(!candidate.isEmpty()||paired()||!same(challenge,code))return;
                        candidate=hash;
                        try {
                            while(approved.isEmpty() && candidate.equals(hash) && listener==server
                                && SystemClock.elapsedRealtime()<expires && SystemClock.elapsedRealtime()<lease)wait(500);
                            if(!hash.equals(approved)||listener!=server)return;
                        } finally {
                            if(candidate.equals(hash)){candidate="";approved="";}
                        }
                    }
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
                        synchronized(this){if(waiting!=s)return;waiting=null;}
                        close(s);
                    },6500,TimeUnit.MILLISECONDS);
                    event(first,session);return;
                }
                if(!op.equals("open")&&!op.equals("pair"))return;
                if(iphone&&prefs.getString("wakeKey","").isEmpty()){
                    prefs.edit().putString("wakeKey",android.util.Base64.encodeToString(
                        WakeGatt.keyFor(token),android.util.Base64.NO_WRAP)).apply();
                    syncWake();
                }
                if(control!=null)clearSession();
                log("authenticated");control=s;sid=session=(iphone?"i":"")+Integer.toString(++sequence);
                connectionChanged();
                boolean sync=first.optInt("history")==1;
                enqueue(s,new JSONObject().put("type","ready").put("access",access)
                        .put("phoneName",phoneName()).put("history",1).put("wakeVersion",iphone?1:0).toString());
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
                synchronized(this){
                    if(control!=s)return;
                    String action=request.optString("op");
                    if(iphone&&("wake".equals(action)||"checkRing".equals(action))){
                        checkWake(s,request);continue;
                    }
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
            synchronized(this){if(control==s)clearSession();}
            if(!handed)close(s);
        }
    }
}
}

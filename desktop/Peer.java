package mirrorline;

import com.google.gson.*;
import io.github.yildizib.mirrorline.voice.Pairing;
import javax.net.ssl.*;
import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.nio.file.attribute.*;
import java.security.*;
import java.security.cert.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.function.Consumer;

final class Peer implements AutoCloseable {
    static final HexFormat HEX=HexFormat.of().withUpperCase();
    static final SecureRandom RANDOM=new SecureRandom();
    static final int PORT=45679;
    record Identity(String host,String pin,String secret){
        Identity {
            if(!local(host)||!pin.matches("[0-9A-F]{64}")||
                !secret.matches("[0-9A-F]{64}"))throw new IllegalArgumentException();
        }
        static Identity create(String host,String code){
            byte[] secret=new byte[32];RANDOM.nextBytes(secret);
            return new Identity(host,code,HEX.formatHex(secret));
        }
    }
    static final Path FILE=Path.of(System.getProperty("user.home"),"AppData","Local","MirrorLinePlus","windows.pair");
    static Identity load() throws IOException{
        if(!Files.exists(FILE))return null;
        List<String> lines=Files.readAllLines(FILE);
        if(lines.size()!=3||lines.get(1).length()!=64)throw new IOException();
        return new Identity(lines.get(0),lines.get(1),lines.get(2));
    }
    static void save(Identity profile) throws IOException{save(profile,FILE);}
    static Path privateTemp(Path file) throws IOException{
        Path directory=Files.createDirectories(file.getParent());
        Path tmp=Files.createTempFile(directory,"save",".tmp");
        try{
            AclFileAttributeView permissions=Files.getFileAttributeView(tmp,AclFileAttributeView.class);
            if(permissions==null)throw new IOException("Windows kullanıcı izinleri bulunamadı.");
            var account=new com.sun.security.auth.module.NTSystem();
            permissions.setAcl(List.of(AclEntry.newBuilder().setType(AclEntryType.ALLOW)
                 .setPrincipal(tmp.getFileSystem().getUserPrincipalLookupService().lookupPrincipalByName(
                     account.getDomain()+"\\"+account.getName()))
                 .setPermissions(EnumSet.allOf(AclEntryPermission.class)).build()));
            return tmp;
        }catch(IOException | RuntimeException e){Files.deleteIfExists(tmp);throw e;}
    }
    static void save(Identity profile,Path file) throws IOException{
        if(profile.pin.length()!=64)throw new IOException();
        Path tmp=privateTemp(file);
        try{
            Files.write(tmp,List.of(profile.host,profile.pin,profile.secret));
            Files.move(tmp,file,StandardCopyOption.REPLACE_EXISTING,StandardCopyOption.ATOMIC_MOVE);
        }finally{Files.deleteIfExists(tmp);}
    }
    static boolean local(String ip){
        if(ip==null||!ip.matches("[0-9]{1,3}(\\.[0-9]{1,3}){3}"))return false;
        String[] parts=ip.split("\\.");byte[] octets=new byte[4];
        for(int i=0;i<4;i++){
            int value=Integer.parseInt(parts[i]);
            if(value>255||!Integer.toString(value).equals(parts[i]))return false;
            octets[i]=(byte)value;
        }
        try{return InetAddress.getByAddress(octets).isSiteLocalAddress();}
        catch(UnknownHostException e){return false;}
    }
    static String text(JsonObject j,String k){
        return j.has(k)&&j.get(k).isJsonPrimitive()?j.get(k).getAsString():"";
    }
    static JsonObject json(String...kv){
        JsonObject j=new JsonObject();
        for(int i=0;i<kv.length;i+=2)j.addProperty(kv[i],kv[i+1]);
        return j;
    }
    static JsonObject read(DataInputStream in)throws IOException{
        int n=in.readInt();if(n<2||n>262144)throw new IOException();
        byte[] data=new byte[n];in.readFully(data);
        return JsonParser.parseString(new String(data,StandardCharsets.UTF_8)).getAsJsonObject();
    }
    static void send(OutputStream stream,JsonObject payload)throws IOException{
        byte[] data=payload.toString().getBytes(StandardCharsets.UTF_8);
        if(data.length>32768)throw new IOException();
        DataOutputStream out=new DataOutputStream(stream);
        out.writeInt(data.length);out.write(data);out.flush();
    }
    static String certificate(X509Certificate leaf) throws CertificateException{
        try{return HEX.formatHex(MessageDigest.getInstance("SHA-256").digest(leaf.getEncoded()));}
        catch(GeneralSecurityException e){throw new CertificateException(e);}
    }
    static SSLSocket dial(Identity identity)throws Exception{
        SSLContext ctx=SSLContext.getInstance("TLS");
        ctx.init(null,new TrustManager[]{new X509TrustManager(){
            public X509Certificate[] getAcceptedIssuers(){return new X509Certificate[0];}
            public void checkClientTrusted(X509Certificate[] c,String auth)throws CertificateException{throw new CertificateException();}
            public void checkServerTrusted(X509Certificate[] c,String auth)throws CertificateException{
                if(c==null||c.length==0||!certificate(c[0]).equals(identity.pin))throw new CertificateException();
            }
        }},RANDOM);
        SSLSocket s=(SSLSocket)ctx.getSocketFactory().createSocket();
        try{
            s.setEnabledProtocols(new String[]{"TLSv1.2"});
            s.setSoTimeout(9000);s.setTcpNoDelay(true);
            s.connect(new InetSocketAddress(identity.host,PORT),3200);
            s.startHandshake();
            return s;
        }catch(Exception e){s.close();throw e;}
    }
    static boolean valid(String code){
        return code.length()==8&&code.chars().allMatch(c->Pairing.ALPHABET.indexOf(c)>=0);
    }
    // Only answers to a fresh local discovery request are considered. The
    // fingerprint is a candidate until J-PAKE succeeds, never a login key.
    static List<Identity> discover(Identity saved)throws Exception{
        byte[] id=new byte[16];RANDOM.nextBytes(id);
        String prefix="MLD1 "+(saved==null?"P":"R")+" "+HEX.formatHex(id);
        byte[] query=prefix.getBytes(StandardCharsets.US_ASCII);
        Set<InetAddress> targets=new LinkedHashSet<>();
        for(NetworkInterface n:Collections.list(NetworkInterface.getNetworkInterfaces())){
            if(!n.isUp()||n.isLoopback())continue;
            for(InterfaceAddress addr:n.getInterfaceAddresses())
                if(addr.getAddress() instanceof Inet4Address&&addr.getAddress().isSiteLocalAddress()&&addr.getBroadcast()!=null)
                    targets.add(addr.getBroadcast());
        }
        Map<String,Identity> found=new LinkedHashMap<>();
        try(DatagramSocket socket=new DatagramSocket()){
            socket.setBroadcast(true);socket.setSoTimeout(240);
            byte[] buf=new byte[156];
            for(int round=0;round<4&&found.isEmpty();round++){
                for(var host:targets)try{
                    socket.send(new DatagramPacket(query,query.length,host,Pairing.DISCOVERY));
                }catch(IOException ignored){}
                long limit=System.nanoTime()+520_000_000L;
                while(System.nanoTime()<limit&&found.size()<4){
                    DatagramPacket packet=new DatagramPacket(buf,buf.length);
                    try{socket.receive(packet);}catch(SocketTimeoutException e){continue;}
                    String host=packet.getAddress().getHostAddress();
                    String response=new String(buf,0,packet.getLength(),StandardCharsets.US_ASCII);
                    if(!local(host)||!response.startsWith(prefix+" "))continue;
                    String pin=response.substring(prefix.length()+1);
                    if(!pin.matches("[A-F0-9]{64}"))continue;
                    if(saved!=null&&!saved.pin.equals(pin))continue;
                    found.putIfAbsent(host,saved==null?Identity.create(host,pin):new Identity(host,pin,saved.secret));
                }
            }
        }
        return new ArrayList<>(found.values());
    }
    private SSLSocket connect(boolean pairing)throws Exception{
        if(!pairing)try{return dial(identity);}catch(IOException ignored){}
        List<Identity> candidates=discover(pairing?null:identity);
        if(candidates.isEmpty())throw new NoRouteToHostException();
        for(Identity candidate:candidates){
            if(closed)throw new IOException();
            SSLSocket s=null;
            try{
                s=dial(candidate);
                if(pairing){
                    send(s.getOutputStream(),json("op","pair"));
                    Pairing.verify(s,false,pass,candidate.pin);
                }
                identity=candidate;
                return s;
            }catch(Exception e){drop(s);}
        }
        throw new IOException();
    }
    static final ExecutorService IO=Executors.newCachedThreadPool(r->{Thread t=new Thread(r,"MirrorLine");t.setDaemon(true);return t;});
    final ScheduledExecutorService writer=Executors.newSingleThreadScheduledExecutor(r->{
        Thread t=new Thread(r,"Windows mesajları");t.setDaemon(true);return t;});
    volatile Identity identity;
    volatile String pass;
    volatile SSLSocket socket;
    volatile boolean closed;
    Consumer<JsonObject> onMessage;
    Consumer<String> offline;
    Consumer<JsonObject> ready;
    Peer(Identity profile,String code){identity=profile;pass=code;}
    void start(){
        writer.scheduleWithFixedDelay(()->submit(json("op","ping")),10,10,TimeUnit.SECONDS);
        IO.execute(this::run);
    }
    boolean submit(JsonObject request){
        SSLSocket s=socket;
        if(s==null||closed)return false;
        try{writer.execute(()->{
            if(s!=socket||closed)return;
            try{send(s.getOutputStream(),request);}
            catch(Exception e){drop(s);}
        });return true;}catch(RejectedExecutionException e){return false;}
    }
    private void run(){
        while(!closed){
            boolean pairing=!pass.isEmpty();
            String failure="Telefon çevrimdışı. Bağlantı yeniden deneniyor.";
            try(SSLSocket s=connect(pairing)){
                if(closed)return;
                var in=new DataInputStream(s.getInputStream());
                send(s.getOutputStream(),json("op",pairing?"enrol":"open","token",identity.secret,"history","1"));
                JsonObject welcome=read(in);
                if(!text(welcome,"type").equals("ready"))throw new IOException();
                s.setSoTimeout(38000);
                synchronized(this){
                    if(closed)return;
                    String pin=certificate((X509Certificate)s.getSession().getPeerCertificates()[0]);
                    identity=new Identity(identity.host,pin,identity.secret);
                    failure="Eşleşme kaydedilemedi. Windows dosya izinlerini kontrol et.";
                    if(pairing||!identity.equals(load()))save(identity);
                    pass="";pairing=false;socket=s;
                    ready.accept(welcome);
                }
                failure="Bağlantı kesildi. Yeniden deneniyor.";
                var fragments=new ByteArrayOutputStream();
                while(!closed){
                    var message=read(in);
                    if("history_fragment".equals(text(message,"type"))){
                        fragments.write(Base64.getDecoder().decode(text(message,"part")));
                        if(fragments.size()>16*1024*1024)throw new IOException();
                        if(!message.get("last").getAsBoolean())continue;
                        message=JsonParser.parseString(fragments.toString(StandardCharsets.UTF_8)).getAsJsonObject();
                        fragments.reset();
                        if(!Set.of("call_history","sms_history","notification_history").contains(text(message,"type")))throw new IOException();
                    }
                    if(!"pong".equals(text(message,"type")))onMessage.accept(message);
                }
            }catch(NoRouteToHostException e){
                if(pairing)failure="Telefon bulunamadı. Aynı Wi-Fi ağında olduğundan ve kodun göründüğünden emin ol.";
            }catch(SSLHandshakeException e){
                failure="Telefon kimliği doğrulanamadı. Güncel kodu kontrol et.";
            }catch(Exception e){
                if(pairing&&!failure.startsWith("Eşleşme"))failure="Eşleşme kurulamadı. Telefonda görünen güncel kodu gir.";
            }finally{socket=null;}
            if(closed)return;
            offline.accept(failure);
            if(pairing){writer.shutdownNow();return;}
            try{Thread.sleep(4500);}catch(InterruptedException e){return;}
        }
    }
    static void drop(Socket s){
        if(s!=null)try{s.close();}catch(Exception ignored){}
    }
    public synchronized void close(){
        closed=true;writer.shutdownNow();
        SSLSocket s=socket;socket=null;IO.execute(()->drop(s));
    }
}

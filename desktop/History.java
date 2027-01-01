package mirrorline;

import com.google.gson.Gson;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.GeneralSecurityException;
import java.util.*;
import java.util.concurrent.*;
import java.util.function.Consumer;
import javax.crypto.*;
import javax.crypto.spec.*;
import static mirrorline.Peer.*;

/** Durable, per-pair history. No reply capabilities, call controls, audio,
 * or pairing credentials are present in the serialized model. */
final class History {
    private static final Gson GSON=new Gson();
    private static final byte[] FORMAT={'M','L','H',1};
    private final Path file;
    private final SecretKeySpec key;
    private final ExecutorService writer=Executors.newSingleThreadExecutor(task->{
        Thread thread=new Thread(task,"MirrorLine history");thread.setDaemon(true);return thread;
    });
    private boolean closed;
    private volatile boolean failed;

    record Row(int tab,String id,long at,String title,String body,String address,String status){
        static Row of(MirrorLine.Entry e){
            return new Row(e.tab,e.id,e.at,e.title,e.body,e.address,e.status);
        }
        MirrorLine.Entry restore(){
            String safe=switch(status){
                case "Gönderiliyor"->"Gönderim doğrulanamadı";
                case "Çalıyor","Yanıtlandı"->"Gelen arama";
                default->status;
            };
            var e=new MirrorLine.Entry(tab,id,title,body,safe);
            e.address=address;e.setTime(at);return e;
        }
    }
    record Snapshot(String phone,List<Row> rows,Set<String> hidden){}
    History(Identity identity,Path directory)throws GeneralSecurityException{
        byte[] pin=HEX.parseHex(identity.pin());
        Mac mac=Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(HEX.parseHex(identity.secret()),"HmacSHA256"));
        mac.update("MirrorLine archive file v1".getBytes(StandardCharsets.US_ASCII));
        file=directory.resolve("history-"+HEX.formatHex(mac.doFinal(pin)).substring(0,24)+".mlh");
        mac.update("MirrorLine local history v1".getBytes(StandardCharsets.US_ASCII));
        key=new SecretKeySpec(mac.doFinal(pin),"AES");
    }
    private Cipher cipher(int mode,byte[] nonce)throws GeneralSecurityException {
        Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
        cipher.init(mode,key,new GCMParameterSpec(128,nonce));
        cipher.updateAAD(FORMAT);
        return cipher;
    }
    Snapshot load()throws Exception{
        if(!Files.exists(file))return new Snapshot("",List.of(),Set.of());
        byte[] bytes=Files.readAllBytes(file);
        if(bytes.length<32||!Arrays.equals(FORMAT,Arrays.copyOf(bytes,4)))throw new IOException("Unreadable history");
        byte[] plain=cipher(Cipher.DECRYPT_MODE,Arrays.copyOfRange(bytes,4,16)).doFinal(bytes,16,bytes.length-16);
        var data=GSON.fromJson(new String(plain,StandardCharsets.UTF_8),Snapshot.class);
        if(data==null||data.rows==null||data.hidden==null||data.phone==null)throw new IOException();
        return data;
    }
    private void write(Snapshot snapshot)throws Exception{
        byte[] nonce=new byte[12];RANDOM.nextBytes(nonce);
        var data=cipher(Cipher.ENCRYPT_MODE,nonce).doFinal(GSON.toJson(snapshot).getBytes(StandardCharsets.UTF_8));
        Path tmp=privateTemp(file);
        try{
            try(FileOutputStream stream=new FileOutputStream(tmp.toFile())){
                stream.write(FORMAT);stream.write(nonce);stream.write(data);stream.getFD().sync();
            }
            Files.move(tmp,file,StandardCopyOption.ATOMIC_MOVE,StandardCopyOption.REPLACE_EXISTING);
        }finally{Files.deleteIfExists(tmp);}
    }
    // Capture immutable values on the UI thread and write on one worker. A
    // receipt is only returned after its corresponding deletion is durable.
    void save(String phone,List<MirrorLine.Entry> items,Set<String> hidden,Consumer<Boolean> callback){
        if(closed)return;
        var snapshot=new Snapshot(phone,items.stream().map(Row::of).toList(),Set.copyOf(hidden));
        writer.execute(()->{
            try{write(snapshot);failed=false;}catch(Exception e){failed=true;}
            callback.accept(!failed);
        });
    }
    void finish()throws IOException{
        closed=true;writer.shutdown();
        try{
            if(!writer.awaitTermination(15,TimeUnit.SECONDS)||failed)throw new IOException("History not saved");
        }catch(InterruptedException e){Thread.currentThread().interrupt();throw new IOException(e);}
    }
    void forget()throws IOException{
        finish();Files.deleteIfExists(file);
    }
}

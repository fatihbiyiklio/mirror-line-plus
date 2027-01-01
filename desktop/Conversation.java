package mirrorline;

import javax.net.ssl.SSLSocket;
import javax.sound.sampled.*;
import java.io.*;
import java.util.*;
import java.util.concurrent.CompletableFuture;
import java.util.function.Consumer;
import static mirrorline.Peer.*;

final class Conversation implements AutoCloseable {
    static final int BYTES=640;
    static final AudioFormat PCM=new AudioFormat(16000,16,1,true,false);
    record Device(String label,Mixer.Info info) { public String toString(){return label;} }
    static Device[] devices(boolean mic){
        List<Device> result=new ArrayList<>();
        result.add(new Device("Sistem varsayılanı",null));
        Line.Info format=new DataLine.Info(mic?TargetDataLine.class:SourceDataLine.class,PCM);
        for(Mixer.Info info:AudioSystem.getMixerInfo())try{
            if(AudioSystem.getMixer(info).isLineSupported(format)){
                String name=info.getName();
                if(!name.startsWith("Port "))result.add(new Device(name,info));
            }
        }catch(RuntimeException ignored){}
        return result.toArray(Device[]::new);
    }
    private static DataLine open(Device dev,boolean mic)throws Exception{
        Line.Info format=new DataLine.Info(mic?TargetDataLine.class:SourceDataLine.class,PCM);
        return (DataLine)(dev.info()==null?AudioSystem.getLine(format):AudioSystem.getMixer(dev.info()).getLine(format));
    }
    final Identity peer;
    final String id;
    final Device mic,speaker;
    volatile boolean closed,live,muted,ending;
    volatile SSLSocket socket;
    volatile TargetDataLine capture;
    volatile SourceDataLine playback;
    final Object write=new Object();
    Consumer<String> done;
    Consumer<Boolean> connected;
    Conversation(Identity p,String call,Device input,Device output){peer=p;id=call;mic=input;speaker=output;}
    void start(){IO.execute(this::run);}
    private void run(){
        String reason="Mikrofon veya hoparlör açılamadı. Ses aygıtlarını ve izinleri kontrol et.";
        try(TargetDataLine input=(TargetDataLine)open(mic,true);
            SourceDataLine output=(SourceDataLine)open(speaker,false)){
            capture=input;playback=output;
            input.open(PCM,BYTES*8);output.open(PCM,BYTES*8);
            if(closed)return;
            reason="Ses bağlantısı kurulamadı. Shizuku ve arama izinlerini kontrol et.";
            try(SSLSocket s=dial(peer)){
                socket=s;
                if(closed)return;
                s.setSoTimeout(17000);
                var in=new DataInputStream(s.getInputStream());
                OutputStream out=s.getOutputStream();
                send(out,json("op","answer","token",peer.secret(),"id",id));
                out.write(1);out.flush();
                int path=in.read();
                if((path!=1&&path!=3)||closed)return;
                s.setSoTimeout(5400);
                input.start();output.start();live=true;connected.accept(path==3);
                IO.execute(()->transmit(input,out));
                reason="Ses kesildi. Görüşme SIM kartlı telefonda sürebilir.";
                byte[] frame=new byte[BYTES];
                while(!closed){
                    int kind=in.read();
                    if(kind==4&&ending){reason="Arama sonlandırıldı.";return;}
                    if(kind==5&&ending){reason="Arama kapanmadı. Telefonu kontrol et.";return;}
                    if(kind!=1)return;
                    in.readFully(frame);
                    if(!ending)output.write(frame,0,BYTES);
                }
            }
        }catch(Exception ignored){}
        finally{closed=true;live=false;done.accept(reason);}
    }
    static void pack(byte[] samples,byte[] packet,boolean muted){
        packet[0]=1;
        if(muted)Arrays.fill(packet,1,packet.length,(byte)0);
        else System.arraycopy(samples,0,packet,1,BYTES);
    }
    private void transmit(TargetDataLine input,OutputStream out){
        byte[] frame=new byte[BYTES], packet=new byte[BYTES+1];
        try{
            while(!closed&&!ending){
                int n=input.read(frame,0,BYTES);
                if(n!=BYTES)throw new EOFException();
                pack(frame,packet,muted);
                synchronized(write){
                    if(closed||ending)return;
                    out.write(packet);out.flush();
                }
            }
        }catch(Exception e){if(!closed&&!ending)drop(socket);}
    }
    void hangup(){
        if(closed||ending||!live)return;
        muted=ending=true;
        IO.execute(()->{
            try{
                synchronized(write){
                    OutputStream out=socket.getOutputStream();
                    out.write(2);out.flush();
                }
                Thread.sleep(3500);
            }catch(Exception ignored){}
            if(!closed)drop(socket);
        });
    }
    public void close(){
        closed=true;muted=true;
        IO.execute(()->{
            drop(socket);
            if(capture!=null)capture.close();
            if(playback!=null)playback.close();
        });
    }
}

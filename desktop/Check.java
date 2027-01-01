package mirrorline;

import java.io.*;
import io.github.yildizib.mirrorline.voice.Pairing;
import java.util.concurrent.*;
import java.nio.file.*;
import java.util.*;
import javax.swing.*;
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;
import static mirrorline.Peer.*;

class Check {
    static void require(boolean ok){if(!ok)throw new AssertionError();}
    static boolean protocol(String phoneCode,String pcCode,String pcPin)throws Exception{
        var rx=new PipedInputStream(32768);var tx=new PipedOutputStream(rx);
        var ux=new PipedInputStream(32768);var vx=new PipedOutputStream(ux);
        Future<Boolean> server=IO.submit(()->{
            try(rx;vx){
                Pairing.verify(new DataInputStream(rx),new DataOutputStream(vx),true,phoneCode,"A".repeat(64));
                return true;
            }catch(Exception e){return false;}
        });
        boolean client=false;
        try(ux;tx){
            Pairing.verify(new DataInputStream(ux),new DataOutputStream(tx),false,pcCode,pcPin);client=true;
        }catch(Exception ignored){}
        return server.get(12,TimeUnit.SECONDS)&&client;
    }
    static void preview(MirrorLine view,String name,double scale,int w,int h){
        var frame=view.frame;
        var client=frame.getContentPane();
        frame.setSize(w+frame.getInsets().left+frame.getInsets().right,h+frame.getInsets().top+frame.getInsets().bottom);
        frame.validate();view.render();frame.validate();
        var image=new BufferedImage((int)(w*scale),(int)(h*scale),BufferedImage.TYPE_INT_RGB);
        var g=image.createGraphics();g.scale(scale,scale);
        client.printAll(g);g.dispose();
        try{ImageIO.write(image,"png",new File("ui-"+name+".png"));}catch(Exception e){throw new IllegalStateException(e);}
    }
    static void archiveCheck()throws Exception {
        Path dir=Files.createTempDirectory(Path.of(".").toAbsolutePath(),"history-check-");
        Identity device=Identity.create("192.168.2.121","B".repeat(64));
        MirrorLine app=new MirrorLine();
        try{
            app.initializeHistory(new History(device,dir));
            app.showName("Örnek Galaxy");
            require(app.phoneLabel.getText().equals(app.settingsName.getText()));
            app.access=7;app.beginSync(true);
            var chunk=new com.google.gson.JsonArray();
            for(int i=0;i<382;i++)chunk.add(json("id","s"+i,"at",Long.toString(123450000L+i),
                "title","Kişi","body","secret-example","address","123","direction","incoming"));
            var page=json();page.add("rows",chunk);
            var past=new com.google.gson.JsonArray();
            past.add(json("id","past","title","Kişi","at","123400000","status","missed","app","Demo"));
            var old=json();old.add("rows",past);
            app.stageHistory(page,1);app.stageHistory(page,1);
            app.stageHistory(old,2);app.stageHistory(old,3);
            app.completeSync();require(app.list.size()==384&&app.call.isEmpty());
            require(app.list.get(0).id.equals("s381")&&app.list.get(0).at==123450381L);
            app.forgetEntries(List.of(app.find("s2")));
            var alert=new MirrorLine.Entry(3,"active","Kişi","örnek","Chat");alert.token="ephemeral";
            app.add(alert);
            app.historyStore.finish();
            Path file;
            try(var files=Files.list(dir)){file=files.findFirst().orElseThrow();}
            require(!new String(Files.readAllBytes(file),java.nio.charset.StandardCharsets.ISO_8859_1).contains("secret-example"));
            app=new MirrorLine();
            app.initializeHistory(new History(new Identity("192.168.1.54",device.pin(),device.secret()),dir));
            require(app.deviceName.equals("Örnek Galaxy")&&app.find("s2")==null&&app.list.size()==384);
            require(app.find("active").token.isEmpty());
            app.access=7;app.beginSync(true);app.stageHistory(page,1);
            var delete=json();delete.add("ids",com.google.gson.JsonParser.parseString("[\"s3\"]"));
            app.removeRemote(delete,1,"");
            app.completeSync();require(app.find("s3")==null&&app.find("s2")==null&&app.list.size()==383);
            app.beginSync(true);app.stageHistory(old,2);app.endSession();require(app.pendingHistory.isEmpty());
            app.historyStore.finish();
            History another=new History(Identity.create("192.168.2.121","B".repeat(64)),dir);
            require(another.load().rows().isEmpty());another.finish();
            History last=new History(device,dir);
            var state=last.load();require(state.rows().size()==383&&state.hidden().size()==2);
            last.forget();require(!Files.exists(file));
            System.out.println("OK: encrypted history, 382 SMS, deduplication, original times, offline clear, restart, isolation, no stale call/reply");
        }finally{
            app.messages.stop();app.frame.dispose();
            Files.deleteIfExists(dir);
        }
    }
    static void run()throws Exception{
        try{
            require(valid("AX5S2XS7")&&!valid("AX5S2XS")&&!valid("AX5S2XS0"));
            require(protocol("AX5S2XS7","AX5S2XS7","A".repeat(64)));
            require(!protocol("AX5S2XS7","AX5S2XS2","A".repeat(64)));
            require(!protocol("AX5S2XS7","AX5S2XS7","B".repeat(64)));
            Path test=Files.createTempFile(Path.of(".").toAbsolutePath(),"mock-stream-",".tmp");
            try{
                save(Identity.create("192.168.2.1","A".repeat(64)),test);
                require(Files.readAllLines(test).size()==3);
            }finally{Files.deleteIfExists(test);}
            var out=new ByteArrayOutputStream();
            send(out,json("type","check","text","Çağrı ♾️ ❤️ 👍🏽 👩‍💻"));
            require(text(read(new DataInputStream(new ByteArrayInputStream(out.toByteArray()))),"text").equals("Çağrı ♾️ ❤️ 👍🏽 👩‍💻"));
            require(local("192.168.1.22")&&!local("8.8.8.8")&&!local("192.168.1.512"));
            byte[] frame=new byte[640],packet=new byte[641];Arrays.fill(frame,(byte)12);
            Conversation.pack(frame,packet,false);require(packet[0]==1&&packet[640]==12);
            Conversation.pack(frame,packet,true);for(int i=1;i<641;i++)require(packet[i]==0);
            SwingUtilities.invokeAndWait(()->{
                try{archiveCheck();}catch(Exception e){throw new IllegalStateException(e);}
                var view=new MirrorLine();
                var caption=MirrorLine.label("Örnek\u267E\uFE0F",15,true,Fluent.TEXT);
                require(caption.getText().equals("Örnek\u267E\uFE0F"));
                EmojiCheck.run();
                view.online=true;view.access=3;view.tabs[3].doClick();
                require(view.empty.getText().contains("bildirimleri aç"));
                view.online=false;view.tabs[0].doClick();
                var event=json("type","sms_incoming");event.add("data",json("id","one","address","123","body","İletişim"));
                view.receive(event);require(view.list.size()==1);
                require(view.list.get(0).body.equals("İletişim"));
                for(String id:List.of("n1","n2")){
                    var note=json("type","notification_mirrored");
                    note.add("data",json("id",id,"replyToken",id,"appName","Chat","nativeId","shared","text","Test"));
                    view.receive(note);
                }
                view.draft(view.find("n1"));
                var del=json("type","notification_delete");
                del.add("data",com.google.gson.JsonParser.parseString("{\"ids\":[\"n1\",\"one\"]}"));
                view.receive(del);view.receive(del);
                require(view.list.size()==2&&view.find("n2")!=null&&view.target.isEmpty()&&view.find("one")!=null);
                view.tabs[3].doClick();require(view.clear.getText().equals("Tümünü temizle"));
                view.tabs[0].doClick();
                var cdel=json("type","call_delete");
                cdel.add("data",com.google.gson.JsonParser.parseString("{\"ids\":[\"one\",\"n2\",\"two\"]}"));
                view.add(new MirrorLine.Entry(2,"two","Test","","Bitti"));view.receive(cdel);
                require(view.list.size()==2&&view.find("two")==null);
                cdel.addProperty("type","sms_delete");view.receive(cdel);
                require(view.list.size()==1&&view.find("n2")!=null);
                view.list.clear();view.render();view.info("");
                view.frame.addNotify();view.frame.validate();
                view.navigate(4);preview(view,"pair",1,955,650);
                view.profile=Identity.create("192.168.1.21","A".repeat(64));view.access=7;view.showName("Galaxy A57");view.status(true);
                view.navigate(0);preview(view,"empty",1,1040,676);
                var chat=new MirrorLine.Entry(3,"n3","Mert Yılmaz 👨‍💻","Sunumun son halini gönderdim. Müsait olunca bakabilir misin? 🙏","WhatsApp");
                chat.token="active";view.add(chat);
                view.add(new MirrorLine.Entry(2,"a","Deniz Kaya","","Bitti"));
                var sms=new MirrorLine.Entry(1,"s","Ece Yılmaz","Saat altıda buluşalım mı? ☕","Gelen");sms.address="123";view.add(sms);
                view.add(new MirrorLine.Entry(2,"b","Elif ♾️","","Cevapsız"));
                var msg=new MirrorLine.Entry(1,"m","Can Özdemir","Tamam, birazdan oradayım. 👍🏽😊","Gelen");msg.address="123";view.add(msg);
                for(int i=0;i<view.list.size();i++)
                    view.list.get(i).time=java.time.LocalDate.now().atTime(17,13).minusMinutes(i*7L);
                view.tabs[3].doClick();view.tabs[0].doClick();
                preview(view,"main",1,1080,738);
                view.tabs[1].doClick();require(view.clear.getText().equals("Tümünü temizle")&&view.deletable().size()==2);
                view.search.setText("👍🏽");require(view.rows.getComponentCount()==1);
                view.search.setText("Özdemir");require(view.rows.getComponentCount()==1);
                view.search.setText("");view.draft(msg);
                view.body.setText("Harika, görüşürüz! 👋");view.body.decorate();
                preview(view,"sms",1.25,928,637);
                require(view.body.getText().endsWith("👋"));view.body.setText("");
                view.dismiss.doClick();view.tabs[2].doClick();view.call="b";view.caller="Elif ♾️";view.callPanel();
                require(view.clear.getText().equals("Tümünü temizle")&&view.deletable().size()==1);
                preview(view,"ringing",1.5,895,604);
                view.tabs[0].doClick();view.caller="Deniz Kaya 💙";
                view.talk=new Conversation(view.profile,"demo",null,null);
                view.talk.live=true;view.start=System.nanoTime()-157000000000L;
                view.callPanel();view.tick();view.info("Görüşme bilgisayarda.");
                require(view.mute.isVisible()&&view.reject.isVisible()&&!view.answer.isVisible());
                preview(view,"live",1.25,1100,822);
                view.talk=null;view.start=0;view.info("");
                view.call="";view.callPanel();view.navigate(4);preview(view,"settings",1,890,592);
                try(var ico=new FileOutputStream("mirrorline.ico")){
                    var png=new ByteArrayOutputStream();ImageIO.write(view.icon,"png",png);
                    var header=java.nio.ByteBuffer.allocate(22).order(java.nio.ByteOrder.LITTLE_ENDIAN);
                    header.putShort((short)0).putShort((short)1).putShort((short)1).put((byte)64).put((byte)64)
                      .putShort((short)0).putShort((short)1).putShort((short)32).putInt(png.size()).putInt(22);
                    ico.write(header.array());png.writeTo(ico);
                }catch(Exception e){throw new IllegalStateException(e);}
                view.frame.dispose();
            });
            System.out.println("OK: JPAKE match / mismatch / pin binding, Windows ACL, UI x3 scales, search, SMS, call & notification clear, PCM, mute, framing, LAN");
        }finally{for(var w:java.awt.Window.getWindows())w.dispose();}
    }
}

package mirrorline;

import javax.swing.*;
import javax.swing.text.StyleConstants;
import java.awt.*;
import java.awt.image.BufferedImage;

/** Synthetic test data only. Run through MirrorLinePlus.jar --check. */
final class EmojiCheck {
    private static void check(boolean pass,String reason){
        if(!pass)throw new AssertionError(reason);
    }
    private static int colored(JComponent c){
        c.setSize(400,60);c.doLayout();
        var image=new BufferedImage(400,60,BufferedImage.TYPE_INT_RGB);
        var paint=image.createGraphics();
        c.printAll(paint);paint.dispose();
        int total=0;
        for(int y=0;y<60;y++)for(int x=0;x<400;x++){
            Color p=new Color(image.getRGB(x,y));
            if(p.getRed()-p.getBlue()>50)total++;
        }
        return total;
    }
    static void run(){
        String example="Ece ♾️❤️😊👩🏽‍💻🇹🇷👨‍👩‍👧‍👦1️⃣";
        var segments=Emoji.spans(example);
        check(segments.size()==7,"clusters: "+segments.size());
        check(Emoji.spans("İstanbul 123 # * !").isEmpty(),"digits");
        check(Emoji.spans("♥\ufe0e").isEmpty(),"text presentation");
        var label=MirrorLine.label("Elif ❤️🙂",16,true,Fluent.TEXT);
        check(label.getText().equals("Elif ❤️🙂")&&colored(label)>55,"label color");
        var body=new Emoji.Pane();body.setFont(Fluent.UI);body.setForeground(Color.WHITE);
        body.setText("Biletler hazır! 😃👍🏽 🔥");body.decorate();
        check(colored(body)>50,"message color");
        body.setText(example);body.decorate();body.selectAll();
        check(example.equals(body.getText())&&example.equals(body.getSelectedText()),"copy unchanged");
        var doc=body.getStyledDocument();
        for(var span:segments){
            var element=doc.getCharacterElement(span.start());
            check(StyleConstants.getIcon(element.getAttributes())!=null&&element.getEndOffset()==span.end(),"adjacent glyphs");
        }
        body.setCaretPosition(doc.getLength());body.replaceSelection(" tamam");body.decorate();
        check(body.getText().equals(example+" tamam"),"edit unchanged");
        check(StyleConstants.getIcon(doc.getCharacterElement(example.length()).getAttributes())==null,"typing after emoji");
        body.setText("Mesaj 😊\nİkinci satır 🙌");body.decorate();
        check(body.getText().equals("Mesaj 😊\nİkinci satır 🙌"),"newlines");
        System.out.println("OK: emoji colors, text presentation, sequences, selection, clipboard text and editing");
    }
}

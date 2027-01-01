package mirrorline;

import java.awt.*;
import java.awt.font.*;
import java.awt.image.BufferedImage;
import java.io.*;
import java.text.AttributedString;
import java.util.*;
import java.util.List;
import java.util.zip.*;
import javax.imageio.ImageIO;
import javax.swing.*;
import javax.swing.event.*;
import javax.swing.text.*;

/** Local Twemoji glyphs. Match complete sequences before individual code points.
 * Text in the model, clipboard, history and wire protocol stays Unicode. */
final class Emoji {
    private Emoji() {}
    private static final class Node {
        final Map<Integer,Node> next=new HashMap<>();
        byte[] png;
    }
    private static final Node ROOT=load();
    private static Node load(){
        Node root=new Node();
        try(var stream=Emoji.class.getResourceAsStream("/twemoji.zip")){
            if(stream==null)return root;
            try(var zip=new ZipInputStream(stream)){
                for(ZipEntry entry;(entry=zip.getNextEntry())!=null;){
                    String file=entry.getName();
                    if(!file.endsWith(".png"))continue;
                    Node node=root;
                    for(String part:file.substring(0,file.length()-4).split("-")){
                        int cp=Integer.parseInt(part,16);
                        if(cp!=0xfe0f)node=node.next.computeIfAbsent(cp,key->new Node());
                    }
                    node.png=zip.readAllBytes();
                }
            }
        }catch(IOException|NumberFormatException ignored){/* Plain text still works without artwork. */}
        return root;
    }

    // Only the glyphs currently needed by Swing are decoded. Bound the image cache.
    private static final Map<Node,BufferedImage> images=new LinkedHashMap<>(64,.75f,true){
        protected boolean removeEldestEntry(Map.Entry<Node,BufferedImage> e){return size()>192;}
    };
    private static BufferedImage image(Node n){
        return images.computeIfAbsent(n,key->{
            try{return ImageIO.read(new ByteArrayInputStream(key.png));}
            catch(IOException e){return null;}
        });
    }
    record Span(int start,int end,Node node){}
    static List<Span> spans(String text){
        List<Span> spans=new ArrayList<>();
        for(int i=0;i<text.length();){
            int first=text.codePointAt(i),next=i+Character.charCount(first);
            Node node=ROOT.next.get(first),match=null;
            int j=next,end=i;
            while(node!=null){
                boolean presentation=j<text.length()&&text.charAt(j)=='\ufe0f';
                if(presentation)j++;
                if(j<text.length()&&text.charAt(j)=='\ufe0e')break;
                // Keep plain copyright, registered and trademark characters as type.
                if(node.png!=null&&(presentation||first!=0xa9&&first!=0xae&&first!=0x2122)){
                    match=node;end=j;
                }
                if(j>=text.length())break;
                int cp=text.codePointAt(j);
                node=node.next.get(cp);
                j+=Character.charCount(cp);
            }
            if(match==null)i=next;
            else {spans.add(new Span(i,end,match));i=end;}
        }
        return spans;
    }
    static void draw(Node node,Graphics g,int x,int y,int size){
        var p=(Graphics2D)g.create();
        p.setRenderingHint(RenderingHints.KEY_INTERPOLATION,RenderingHints.VALUE_INTERPOLATION_BICUBIC);
        p.drawImage(image(node),x,y,size,size,null);
        p.dispose();
    }
    private static final class Glyph extends GraphicAttribute implements Icon {
        final Node node;
        final int size;
        Glyph(Node node,Font font){
            super(ROMAN_BASELINE);this.node=node;size=Math.round(font.getSize2D()*1.12f);
        }
        public int getIconWidth(){return size+2;}
        public int getIconHeight(){return size;}
        public void paintIcon(Component c,Graphics g,int x,int y){Emoji.draw(node,g,x+1,y,size);}
        public float getAscent(){return size*.83f;}
        public float getDescent(){return size-getAscent();}
        public float getAdvance(){return getIconWidth();}
        public void draw(Graphics2D g,float x,float y){Emoji.draw(node,g,Math.round(x)+1,Math.round(y-getAscent()),size);}
    }

    /** One inline graphic per cluster, without passing contact names to an HTML parser. */
    static final class Label extends JLabel {
        private TextLayout layout;
        private String measured;
        private Font measuredFont;
        private TextLayout layoutForText(){
            String text=getText();Font font=getFont();
            if(text==null||text.isEmpty()||font==null)return null;
            if(text.equals(measured)&&font.equals(measuredFont))return layout;
            measured=text;measuredFont=font;layout=null;
            var runs=spans(text);
            if(runs.isEmpty())return null;
            StringBuilder line=new StringBuilder();
            var locations=new ArrayList<Integer>();
            int offset=0;
            for(var s:runs){
                line.append(text,offset,s.start);
                locations.add(line.length());line.append('\ufffc');offset=s.end;
            }
            line.append(text,offset,text.length());
            var rich=new AttributedString(line.toString());
            rich.addAttribute(TextAttribute.FONT,font);
            for(int i=0;i<runs.size();i++){
                int pos=locations.get(i);
                rich.addAttribute(TextAttribute.CHAR_REPLACEMENT,new Glyph(runs.get(i).node,font),pos,pos+1);
            }
            layout=new TextLayout(rich.getIterator(),getFontMetrics(font).getFontRenderContext());
            return layout;
        }
        public Dimension getPreferredSize(){
            var run=layoutForText();
            if(run==null)return super.getPreferredSize();
            var pad=getInsets();
            return new Dimension(pad.left+pad.right+(int)Math.ceil(run.getAdvance())+1,
                pad.top+pad.bottom+Math.max(getFontMetrics(getFont()).getHeight(),
                (int)Math.ceil(run.getAscent()+run.getDescent()+run.getLeading())));
        }
        protected void paintComponent(Graphics surface){
            var run=layoutForText();
            if(run==null||getIcon()!=null){super.paintComponent(surface);return;}
            var g=Fluent.pen(surface);
            var pad=getInsets();int width=getWidth()-pad.left-pad.right;
            int x=pad.left;float y=pad.top+(getHeight()-pad.top-pad.bottom+run.getAscent()-run.getDescent())/2;
            g.setFont(getFont());g.setColor(getForeground());
            if(run.getAdvance()>width){
                int edge=width-g.getFontMetrics().stringWidth("…");
                g.drawString("…",x+Math.max(0,edge),y);
                g.clipRect(x,0,Math.max(0,edge),getHeight());
            }else if(getHorizontalAlignment()==CENTER)x+=(int)(width-run.getAdvance())/2;
            else if(getHorizontalAlignment()==RIGHT)x+=(int)(width-run.getAdvance());
            run.draw(g,x,y);g.dispose();
        }
    }

    /** Styled character runs retain all original UTF-16 units, including joiners.
     * Editing or pasting beside an emoji must not extend its icon to subsequent text. */
    static class Pane extends JTextPane {
        private boolean queued;
        Pane(){
            setOpaque(false);
            putClientProperty("html.disable",true);
            getDocument().addDocumentListener(new DocumentListener(){
                public void insertUpdate(DocumentEvent event){schedule();}
                public void removeUpdate(DocumentEvent event){schedule();}
                public void changedUpdate(DocumentEvent event){}
            });
        }
        private void schedule(){
            if(queued)return;
            queued=true;
            SwingUtilities.invokeLater(()->{if(queued)decorate();});
        }
        public String getText(){
            try{return getDocument().getText(0,getDocument().getLength());}
            catch(BadLocationException e){throw new IllegalStateException(e);}
        }
        void decorate(){
            queued=false;
            var doc=getStyledDocument();
            String text=getText();
            if(text.isEmpty())return;
            doc.setCharacterAttributes(0,text.length(),SimpleAttributeSet.EMPTY,true);
            for(var s:spans(text)){
                var attributes=new SimpleAttributeSet();
                StyleConstants.setIcon(attributes,new Glyph(s.node,getFont()));
                doc.setCharacterAttributes(s.start,s.end-s.start,attributes,true);
            }
            getInputAttributes().removeAttributes(getInputAttributes());
        }
        public boolean getScrollableTracksViewportWidth(){return true;}
        public Dimension getPreferredScrollableViewportSize(){
            return new Dimension(225,2*getFontMetrics(getFont()).getHeight()+20);
        }
    }
}

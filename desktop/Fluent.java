package mirrorline;

import javax.swing.*;
import javax.swing.border.*;
import javax.swing.plaf.basic.*;
import javax.swing.text.JTextComponent;
import java.awt.*;
import java.awt.event.*;
import java.awt.geom.*;
import java.awt.image.BufferedImage;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.TimeUnit;

/** Device independent dimensions. The Windows desktop remains responsible
 * for per-monitor DPI scaling, title bar, snap, keyboard and system menus. */
final class Fluent {
    private Fluent(){}
    private static boolean dark(){
        String test=System.getProperty("mirrorline.theme");
        if(test!=null)return test.equals("dark");
        try {
            Process p=new ProcessBuilder(System.getenv("SystemRoot")+"\\System32\\reg.exe",
               "query","HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize",
               "/v","AppsUseLightTheme").redirectErrorStream(true).start();
            if(!p.waitFor(1200,TimeUnit.MILLISECONDS)){p.destroy();return true;}
            if(p.exitValue()==0)return new String(p.getInputStream().readAllBytes(),StandardCharsets.US_ASCII).trim().endsWith("0x0");
        }catch(Exception ignored){}
        return true;
    }
    static final boolean DARK=dark();
    static Color tone(int dark,int light){return new Color(DARK?dark:light);}
    static final Color TEXT=tone(0xf6f6f6,0x191a1c),SECOND=tone(0xc1c3c7,0x555961),
       FAINT=tone(0xabadb3,0x666a72),PANE=tone(0x272729,0xf5f6f8),CARD=tone(0x333335,0xffffff),
       RAIL=tone(0x202126,0xeef2f8),FIELD=tone(0x39393c,0xffffff),EDGE=tone(0x454548,0xe3e4e7),
       OUTLINE=tone(0x222224,0xe0e3e6),ACCENT=tone(0x64cafa,0x0067b8),ON_ACCENT=tone(0x00293c,0xffffff),
       GREEN=tone(0x71d89f,0x137647),RED=tone(0xff999e,0xb22232),AMBER=tone(0xffce7b,0x84590d),
       VIOLET=tone(0xc3b0ff,0x6850b9),BUTTON=tone(0x414144,0xfefefe),DIV=tone(0x49494d,0xe2e3e6);
    static Color alpha(Color c,int a){return new Color(c.getRed(),c.getGreen(),c.getBlue(),a);}
    static final Font UI=new Font("Segoe UI",Font.PLAIN,15),
        MEDIUM=new Font("Segoe UI Semibold",Font.PLAIN,15),
        ICONS=new Font("Segoe Fluent Icons",Font.PLAIN,18);
    static void install(){
        System.setProperty("awt.useSystemAAFontSettings","on");
        System.setProperty("swing.aatext","true");
        for(String id:new String[]{"Button","TextField","TextArea","Label","MenuItem","ToolTip","ComboBox","CheckBox","OptionPane","List","PopupMenu"})
            UIManager.put(id+".font",UI);
        UIManager.put("Label.foreground",TEXT);UIManager.put("Panel.background",CARD);
        UIManager.put("ToolTip.background",CARD);UIManager.put("ToolTip.foreground",TEXT);
        UIManager.put("ToolTip.border",new CompoundBorder(new LineBorder(EDGE),new EmptyBorder(6,10,6,10)));
        UIManager.put("ScrollPane.border",new EmptyBorder(0,0,0,0));
        UIManager.put("TextField.caretForeground",TEXT);UIManager.put("TextArea.caretForeground",TEXT);
    }
    static void hints(Graphics2D g){
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING,RenderingHints.VALUE_ANTIALIAS_ON);
        g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING,RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
        g.setRenderingHint(RenderingHints.KEY_FRACTIONALMETRICS,RenderingHints.VALUE_FRACTIONALMETRICS_ON);
        g.setRenderingHint(RenderingHints.KEY_RENDERING,RenderingHints.VALUE_RENDER_QUALITY);
        g.setRenderingHint(RenderingHints.KEY_STROKE_CONTROL,RenderingHints.VALUE_STROKE_PURE);
    }
    static Graphics2D pen(Graphics g){Graphics2D p=(Graphics2D)g.create();hints(p);return p;}
    static <T extends JComponent> T smooth(T item){
        item.putClientProperty(RenderingHints.KEY_TEXT_ANTIALIASING,RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
        item.putClientProperty("html.disable",true);
        return item;
    }
    static Icon symbol(String symbol,int size,Color color){
        return new Icon(){
            public int getIconWidth(){return size+2;}
            public int getIconHeight(){return size+2;}
            public void paintIcon(Component c,Graphics surface,int x,int y){
                Graphics2D g=pen(surface);
                Color ink=color!=null?color:c.getForeground();
                g.setColor(c.isEnabled()?ink:alpha(ink,110));
                var vector=ICONS.deriveFont((float)size).createGlyphVector(g.getFontRenderContext(),symbol);
                Rectangle2D bounds=vector.getVisualBounds();
                g.drawGlyphVector(vector,(float)(x+(size+2)*.5-bounds.getCenterX()),(float)(y+(size+2)*.5-bounds.getCenterY()));
                g.dispose();
            }
        };
    }
    static JPanel panel(LayoutManager lm){JPanel p=new JPanel(lm);p.setOpaque(false);return p;}
    static JPanel box(LayoutManager lm,Color bg,Color border,int radius,int v,int h){
        JPanel p=new JPanel(lm){
            protected void paintComponent(Graphics surface){
                var g=pen(surface);
                g.setColor(bg);g.fillRoundRect(0,0,getWidth(),getHeight(),radius*2,radius*2);
                if(border!=null){
                    g.setColor(border);
                    g.draw(new RoundRectangle2D.Float(.5f,.5f,getWidth()-1,getHeight()-1,radius*2,radius*2));
                }
                g.dispose();
            }
        };
        p.setOpaque(false);p.setBorder(new EmptyBorder(v,h,v,h));return p;
    }
    static JPanel window(){
        JPanel panel=new JPanel(new BorderLayout()){
            public void paint(Graphics surface){Graphics2D g=pen(surface);super.paint(g);g.dispose();}
            protected void paintComponent(Graphics surface){
                var g=pen(surface);
                g.setPaint(new GradientPaint(8,0,tone(0x1b2631,0xdfeaf7),240,getHeight()*.79f,RAIL));
                g.fillRect(0,0,getWidth(),getHeight());
                g.setPaint(new RadialGradientPaint(10,getHeight(),360,new float[]{0,1},
                    new Color[]{tone(0x252431,0xe8e6f7),alpha(RAIL,0)}));
                g.fillRect(0,0,310,getHeight());g.dispose();
            }
        };
        panel.setOpaque(true);return panel;
    }
    static final int STANDARD=0, PRIMARY=1, QUIET=2, NAV=3, PICKUP=4, END=5;
    static JButton action(String text,String glyph,int style){
        boolean nav=style==NAV;
        Color bg=switch(style){case PRIMARY->ACCENT;case PICKUP->new Color(0x12824b);case END->new Color(0xbd2839);default->BUTTON;};
        Color fg=switch(style){case PRIMARY->ON_ACCENT;case PICKUP,END->Color.WHITE;default->TEXT;};
        JButton b=new JButton(text){
            protected void paintComponent(Graphics surface){
                var g=pen(surface);int w=getWidth(),h=getHeight(),r=nav?9:8;
                boolean hover=getModel().isRollover(),pressed=getModel().isPressed(),sel=nav&&isSelected();
                if(style!=QUIET&&!nav){
                    g.setColor(isEnabled()?bg:alpha(BUTTON,145));g.fillRoundRect(0,0,w,h,r,r);
                    if(style==STANDARD){g.setColor(tone(0x555558,0xd8d9dd));g.draw(new RoundRectangle2D.Float(.5f,.5f,w-1,h-1,r,r));}
                }
                if(hover||pressed||sel){
                    g.setColor(alpha(DARK?Color.WHITE:Color.BLACK,pressed?28:sel?21:14));g.fillRoundRect(0,0,w,h,r,r);
                }
                if(sel){g.setColor(ACCENT);g.fillRoundRect(0,(h-17)/2,3,17,3,3);}
                if(isFocusOwner()&&isFocusPainted()){g.setColor(alpha(fg,180));g.drawRoundRect(2,2,w-4,h-4,6,6);}
                g.dispose();
                var txt=pen(surface);super.paintComponent(txt);txt.dispose();
            }
        };
        b.setUI(new BasicButtonUI(){
            protected void paintText(Graphics surface,AbstractButton button,Rectangle rect,String label){
                Graphics2D p=pen(surface);
                p.setFont(button.getFont());p.setColor(button.isEnabled()?button.getForeground():FAINT);
                p.drawString(label,rect.x,rect.y+p.getFontMetrics().getAscent());p.dispose();
            }
        });
        b.setBackground(bg);b.setForeground(fg);b.setFont(UI.deriveFont(nav?15f:14f));
        b.setContentAreaFilled(false);b.setRolloverEnabled(true);b.setOpaque(false);
        b.setFocusPainted(false);b.setFocusable(true);
        b.addFocusListener(new FocusAdapter(){
            public void focusGained(FocusEvent e){b.setFocusPainted(e.getCause()!=FocusEvent.Cause.MOUSE_EVENT);b.repaint();}
            public void focusLost(FocusEvent e){b.setFocusPainted(false);b.repaint();}
        });
        if(glyph!=null)b.setIcon(symbol(glyph,nav?18:16,null));
        b.setIconTextGap(text.isEmpty()?0:nav?16:9);
        b.setBorder(nav?new EmptyBorder(10,16,10,10):new EmptyBorder(7,text.isEmpty()?9:15,7,text.isEmpty()?9:15));
        if(nav)b.setHorizontalAlignment(SwingConstants.LEFT);
        b.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        return smooth(b);
    }
    static void input(JTextComponent field){
        smooth(field);field.setFont(UI);field.setForeground(TEXT);field.setCaretColor(TEXT);
        field.setSelectionColor(ACCENT);field.setSelectedTextColor(ON_ACCENT);
        field.setOpaque(false);
        field.setBorder(new EmptyBorder(8,12,8,12));
        field.addFocusListener(new FocusAdapter(){
            public void focusGained(FocusEvent e){field.repaint();if(field.getParent()!=null)field.getParent().repaint();}
            public void focusLost(FocusEvent e){focusGained(e);}
        });
    }
    static void drawInput(Graphics2D g,int w,int h,boolean focus){
        g.setColor(focus?tone(0x202022,0xffffff):FIELD);
        g.fillRoundRect(0,0,w,h,10,10);
        g.setColor(EDGE);g.draw(new RoundRectangle2D.Float(.5f,.5f,w-1,h-1,10,10));
        g.setColor(focus?ACCENT:tone(0x919195,0x95979c));g.fillRoundRect(1,h-(focus?2:1),w-2,focus?2:1,3,3);
    }
    static JTextField input(String hint,boolean search){
        JTextField field=new JTextField(11){
            protected void paintComponent(Graphics surface){
                Graphics2D g=pen(surface);drawInput(g,getWidth(),getHeight(),hasFocus());super.paintComponent(g);
                if(getText().isEmpty()){
                    g.setFont(getFont());g.setColor(FAINT);FontMetrics metrics=g.getFontMetrics();
                    g.drawString(hint,getHorizontalAlignment()==CENTER?(getWidth()-metrics.stringWidth(hint))/2:12,
                         (getHeight()+metrics.getAscent()-metrics.getDescent())/2);
                }
                if(search)symbol("\uE721",15,SECOND).paintIcon(this,g,getWidth()-30,(getHeight()-17)/2);
                g.dispose();
            }
        };
        input(field);
        if(search)field.setBorder(new EmptyBorder(8,12,8,36));
        field.getAccessibleContext().setAccessibleName(hint);return field;
    }
    static JScrollPane scroll(Component view){
        JScrollPane p=new JScrollPane(view);p.setBorder(null);p.setOpaque(false);p.getViewport().setOpaque(false);
        p.getViewport().setScrollMode(JViewport.SIMPLE_SCROLL_MODE);
        p.setHorizontalScrollBarPolicy(ScrollPaneConstants.HORIZONTAL_SCROLLBAR_NEVER);
        var bar=p.getVerticalScrollBar();bar.setOpaque(false);bar.setUnitIncrement(24);
        bar.setPreferredSize(new Dimension(9,0));
        bar.setUI(new BasicScrollBarUI(){
            protected void paintThumb(Graphics surface,JComponent c,Rectangle r){
                Graphics2D g=pen(surface);g.setColor(alpha(SECOND,115));g.fillRoundRect(r.x+3,r.y,4,r.height,4,4);g.dispose();
            }
            protected void paintTrack(Graphics g,JComponent c,Rectangle r){}
            protected JButton createDecreaseButton(int i){JButton b=new JButton();b.setPreferredSize(new Dimension(0,0));return b;}
            protected JButton createIncreaseButton(int i){return createDecreaseButton(i);}
        });return p;
    }
    static void toggle(JCheckBox b){
        b.setOpaque(false);b.setForeground(TEXT);b.setFont(UI);b.setFocusPainted(false);b.setIconTextGap(12);
        Icon icon=new Icon(){
            public int getIconWidth(){return 42;}
            public int getIconHeight(){return 22;}
            public void paintIcon(Component c,Graphics surface,int x,int y){
                var g=pen(surface);g.setColor(b.isSelected()?ACCENT:SECOND);
                if(b.isSelected())g.fillRoundRect(x,y+1,40,20,20,20);
                else g.drawRoundRect(x+1,y+1,39,19,19,19);
                g.setColor(b.isSelected()?ON_ACCENT:SECOND);
                g.fillOval(x+(b.isSelected()?24:4),y+5,12,12);g.dispose();
            }
        };
        b.setIcon(icon);b.setSelectedIcon(icon);b.setDisabledIcon(icon);smooth(b);
    }
    static void picker(JComboBox<Conversation.Device> c){
        c.setUI(new BasicComboBoxUI(){
            protected JButton createArrowButton(){return action("","\uE70D",QUIET);}
            public void paintCurrentValueBackground(Graphics g,Rectangle r,boolean focus){}
            public void paint(Graphics surface,JComponent component){
                var g=pen(surface);drawInput(g,component.getWidth(),component.getHeight(),component.hasFocus());super.paint(g,component);g.dispose();
            }
        });
        c.setOpaque(false);c.setBorder(new EmptyBorder(3,6,3,4));c.setFont(UI);c.setForeground(TEXT);c.setBackground(FIELD);
        c.setRenderer(new DefaultListCellRenderer(){
            public Component getListCellRendererComponent(JList<?> list,Object value,int index,boolean selected,boolean focus){
                super.getListCellRendererComponent(list,value,index,selected,focus);
                setFont(UI);setForeground(TEXT);setOpaque(index>=0);setBackground(selected?tone(0x434348,0xe8eef6):CARD);
                setBorder(new EmptyBorder(7,8,7,8));return smooth(this);
            }
        });c.setPreferredSize(new Dimension(330,40));
    }

    // A vector phone and folded message tile for the device and empty states.
    static final class Art implements Icon {
        final int size,kind;
        Art(int size,int kind){this.size=size;this.kind=kind;}
        public int getIconWidth(){return size;}
        public int getIconHeight(){return size;}
        public void paintIcon(Component c,Graphics raw,int x,int y){
            Graphics2D g=pen(raw);g.translate(x,y);g.scale(size/96.,size/96.);
            if(kind==0||kind==1){
                g.setColor(new Color(0,0,0,38));g.fillRoundRect(23,4,51,92,10,10);
                g.setPaint(new GradientPaint(21,2,new Color(0x9eabbf),73,89,new Color(0x586077)));
                g.fillRoundRect(21,1,52,92,10,10);g.setColor(new Color(0x121721));g.fillRoundRect(22,2,50,90,9,9);
                Shape clip=g.getClip();g.clip(new RoundRectangle2D.Double(25,5,44,84,7,7));
                g.setPaint(new GradientPaint(25,12,new Color(0x76dcff),48,77,new Color(0x1742bb)));g.fillRect(25,5,44,84);
                g.setPaint(new GradientPaint(28,65,new Color(0x273cca),67,26,new Color(0x00bbf5)));g.fillOval(12,34,79,85);
                g.setPaint(new GradientPaint(31,68,new Color(0x1723a5),61,57,new Color(0x6296ff)));g.fillOval(37,12,95,84);
                g.setPaint(new GradientPaint(27,76,new Color(0x893dfe),63,92,new Color(0x2e3cc9)));g.fillOval(13,64,78,46);
                g.setColor(new Color(0xe9f0ff));g.fillRoundRect(39,85,16,1,1,1);g.setClip(clip);
                g.setColor(new Color(0x131927));g.fillOval(45,6,4,4);
            }
            if(kind!=0){
                boolean small=kind==1;
                if(small){g.translate(40,41);g.scale(.62,.62);}
                g.setColor(new Color(0,0,0,24));g.fillRoundRect(10,24,77,56,15,15);
                g.setPaint(new GradientPaint(16,16,new Color(0x78dfff),68,80,new Color(0x2068e5)));
                g.fillRoundRect(8,16,79,57,16,16);
                Path2D tail=new Path2D.Double();tail.moveTo(25,69);tail.lineTo(25,86);tail.lineTo(44,69);tail.closePath();g.fill(tail);
                g.setColor(new Color(255,255,255,234));g.fillRoundRect(22,33,50,6,6,6);g.fillRoundRect(22,47,35,6,6,6);
            }
            g.dispose();
        }
    }
    static BufferedImage logo(){
        var img=new BufferedImage(96,96,BufferedImage.TYPE_INT_ARGB);
        var g=img.createGraphics();hints(g);
        g.setPaint(new GradientPaint(12,9,new Color(0x31c6ff),74,93,new Color(0x2854de)));
        g.fillRoundRect(4,4,88,88,23,23);g.setStroke(new BasicStroke(5f));
        g.setColor(Color.WHITE);g.drawRoundRect(19,25,42,30,6,6);
        g.setColor(new Color(0xff,0xff,0xff,228));g.drawRoundRect(39,40,35,30,6,6);
        g.dispose();return img;
    }
    static boolean confirm(JFrame owner,String message,String confirm){
        JDialog dialog=new JDialog(owner,"MirrorLine Plus",true);
        JPanel root=box(new BorderLayout(0,22),CARD,null,0,22,24);
        JTextArea note=new JTextArea(message,0,30);
        note.setFont(UI.deriveFont(16f));note.setForeground(TEXT);note.setOpaque(false);
        note.setEditable(false);note.setLineWrap(true);note.setWrapStyleWord(true);
        note.setSize(370,Short.MAX_VALUE);root.add(smooth(note));
        JPanel actions=panel(new GridLayout(1,2,10,0));
        var no=action("İptal",null,STANDARD);var yes=action(confirm,null,PRIMARY);
        boolean[] result={false};
        no.addActionListener(e->dialog.dispose());yes.addActionListener(e->{result[0]=true;dialog.dispose();});
        actions.add(no);actions.add(yes);root.add(actions,BorderLayout.SOUTH);
        dialog.setContentPane(root);dialog.getRootPane().setDefaultButton(no);
        dialog.getRootPane().registerKeyboardAction(e->dialog.dispose(),KeyStroke.getKeyStroke(KeyEvent.VK_ESCAPE,0),JComponent.WHEN_IN_FOCUSED_WINDOW);
        dialog.setResizable(false);dialog.pack();dialog.setLocationRelativeTo(owner);dialog.setVisible(true);
        dialog.dispose();return result[0];
    }
}

package mirrorline;

import com.google.gson.JsonObject;
import javax.swing.*;
import javax.swing.border.*;
import java.awt.*;
import java.awt.event.*;
import java.awt.image.BufferedImage;
import java.nio.file.*;
import java.nio.channels.*;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.List;
import java.util.concurrent.TimeUnit;

import static mirrorline.Peer.*;

import static mirrorline.Fluent.*;

public final class MirrorLine {
    static final Font PLAIN=UI;
    static final String[] GLYPHS={"\uE80F","\uE8BD","\uE717","\uEA8F","\uE713"};
    static final Locale TR=Locale.forLanguageTag("tr-TR");
    static final DateTimeFormatter TIME=DateTimeFormatter.ofPattern("HH:mm");
    static final String[] TABS={"Genel bakış","SMS","Aramalar","Bildirimler","Ayarlar"};
    static final Path SHORTCUT=Path.of("MirrorLine Plus.lnk").toAbsolutePath();
    static final Path START=Path.of(System.getenv("APPDATA"),"Microsoft","Windows","Start Menu","Programs","Startup","MirrorLine Plus.lnk");
    static class Entry {
        String id,title,body,status,address="",pkg="",token="";
        int tab;long at=System.currentTimeMillis();LocalDateTime time=LocalDateTime.now();
        void setTime(long value){at=value;time=LocalDateTime.ofInstant(Instant.ofEpochMilli(value),ZoneId.systemDefault());}
        Entry(int t,String i,String name,String message,String state){tab=t;id=i;title=name;body=message;status=state;}
    }
    final JFrame frame=new JFrame("MirrorLine Plus");

    final JLabel state=label("",14,false,SECOND),feedback=label("",14,false,SECOND),
        hint=label("",14,false,SECOND),title=label("",21,true,TEXT),phase=label("",14,false,ACCENT),
        warn=label("Paylaşımlı ses açık. SIM telefonunun mikrofonu ve ahizesi de açık kalabilir.",14,true,AMBER),
        compose=label("Yeni SMS",17,true,TEXT),empty=label("",15,false,SECOND),
        page=label("Genel bakış",29,true,TEXT),section=label("",16,true,TEXT),
        emptyTitle=label("",20,true,TEXT),phoneLabel=label("Telefon",16,true,TEXT);
    final JTextField code=input("XXXX-XXXX",false),number=input("Alıcının telefon numarası",false),
        search=input("Geçmişte ara",true);
    final Emoji.Pane body=new Emoji.Pane(){
        protected void paintComponent(Graphics surface){
            var g=pen(surface);super.paintComponent(g);
            if(getText().isEmpty()){
                g.setFont(UI);g.setColor(FAINT);g.drawString("Mesajını yaz",12,8+g.getFontMetrics().getAscent());
            }
            g.dispose();
        }
    };
    final JButton pair=action("Eşleştir",null,PRIMARY),forget=action("Eşleşmeyi kaldır",null,STANDARD),
        answer=action("Yanıtla","\uE717",PICKUP),reject=action("Reddet","\uE778",END),
        mute=action("Sessize al","\uE720",STANDARD),sendButton=action("Gönder","\uE724",PRIMARY),
        reload=action("Yenile","\uE72C",STANDARD),fresh=action("Yeni SMS","\uE710",PRIMARY),
        clear=action("Tümünü temizle","\uE74D",QUIET),
        dismiss=action("","\uE711",QUIET),resetSearch=action("Aramayı temizle",null,STANDARD);
    final JPanel composePanel=box(new BorderLayout(0,10),CARD,OUTLINE,9,14,18),
        livePanel=box(new BorderLayout(14,10),CARD,OUTLINE,9,17,20),
        feed=panel(new BorderLayout(0,12)),top=panel(new BorderLayout(0,16)),actions=panel(new BorderLayout(6,0)),
        content=panel(new BorderLayout(0,14)),lower=panel(new BorderLayout(0,7)),
        history=panel(new CardLayout()),emptyPanel=panel(new GridBagLayout());
    final JScrollPane settings;
    final JPanel audioPanel=panel(new GridBagLayout());
    final JPanel rows=new JPanel(){
        public Dimension getPreferredSize(){
            var size=super.getPreferredSize();
            if(getParent() instanceof JViewport v)size.width=v.getWidth();
            return size;
        }
    };
    final JScrollPane scroller=scroll(rows);
    final javax.swing.Timer messages=new javax.swing.Timer(6500,e->info(""));
    final javax.swing.Timer resize=new javax.swing.Timer(120,e->render());
    final BufferedImage icon=logo();
    final JComboBox<Conversation.Device> mic=new JComboBox<>(),output=new JComboBox<>();
    final JCheckBox ring=new JCheckBox("Gelen aramalarda ses çal",true),
        startup=new JCheckBox("Windows açıldığında başlat");
    final JButton[] tabs=new JButton[TABS.length];
    final List<Entry> list=new ArrayList<>();
    final javax.swing.Timer clock=new javax.swing.Timer(1000,e->tick());
    String call="",caller="",target="",pkg="";
    int tab,access;
    long ringing,start,lastRing;
    boolean busy,online,ending;
    TrayIcon tray;
    Peer link;
    Peer.Identity profile;
    Conversation talk;

    History historyStore;
    String deviceName="";
    boolean syncing,storageIssue;
    int showLimit=80;
    final Set<String> hidden=new HashSet<>(), changedDuringSync=new HashSet<>();
    final Map<String,Entry> pendingHistory=new LinkedHashMap<>();
    final JLabel settingsName=label("Telefon",16,true,TEXT);
    final JButton loadMore=action("Daha fazla göster",null,STANDARD);
    static String key(int tab,String id){return tab+":"+id;}
    static String key(Entry e){return key(e.tab,e.id);}
    static int grant(int tab){return switch(tab){case 1->2;case 2->1;case 3->4;default->0;};}
    static long eventTime(JsonObject data,String field){
        try{long stamp=data.get(field).getAsLong();if(stamp>0)return stamp;}catch(RuntimeException ignored){}
        return System.currentTimeMillis();
    }
    void showName(String name){
        if(name==null||name.isBlank())name=or(deviceName,"Telefon");
        deviceName=name.replaceAll("[\\p{Cntrl}]"," ").strip();
        for(JLabel label:List.of(phoneLabel,settingsName)){
            caption(label,deviceName,MEDIUM.deriveFont(16f));
            label.setMinimumSize(new Dimension(0,label.getPreferredSize().height));
            if(!deviceName.toLowerCase(Locale.ROOT).startsWith("<html"))label.setToolTipText(deviceName);
        }
    }
    void initializeHistory(History storage)throws Exception{
        History.Snapshot archive=storage.load();
        list.clear();hidden.clear();hidden.addAll(archive.hidden());
        for(var row:archive.rows())if(!hidden.contains(key(row.tab(),row.id())))list.add(row.restore());
        historyStore=storage;showName(archive.phone());sortByTime();
    }
    void openHistory(){
        if(profile==null||historyStore!=null)return;
        try{initializeHistory(new History(profile,FILE.getParent()));}
        catch(Exception failure){
            storageIssue=true;
            info("Geçmiş okunamadı. Eski dosya korundu, yeni kayıtlar kaydedilemiyor.");
        }
    }
    void sortByTime(){list.sort(Comparator.comparingLong((Entry e)->e.at).reversed());}
    void persist(){persist("");}
    void persist(String receipt){
        History storage=historyStore;Peer current=link;
        if(storage==null)return;
        storage.save(deviceName,list,hidden,ok->SwingUtilities.invokeLater(()->{
            if(storage!=historyStore)return;
            if(!ok){
                storageIssue=true;info("Geçmiş yazılamadı. Bilgisayardaki boş alanı kontrol et.");return;
            }
            if(!receipt.isBlank()&&link==current&&current!=null)
                current.submit(json("op","received","receipt",receipt));
        }));
    }
    void beginSync(boolean supported){
        pendingHistory.clear();changedDuringSync.clear();syncing=supported;
    }
    void forgetEntries(Collection<Entry> snapshot){
        var ids=new HashSet<String>();
        for(Entry e:snapshot)ids.add(key(e));
        for(Entry e:list)if(ids.contains(key(e))&&removable(e)){
            hidden.add(key(e));pendingHistory.remove(key(e));
        }
        list.removeIf(e->hidden.contains(key(e))&&removable(e));
        persist();render();
    }
    void stageHistory(JsonObject data,int tab){
        if(!syncing||(access&grant(tab))==0||!data.has("rows"))return;
        for(var node:data.getAsJsonArray("rows")){
            var row=node.getAsJsonObject();String id=text(row,"id");
            String key=key(tab,id);
            if(id.isEmpty()||hidden.contains(key)||changedDuringSync.contains(key))continue;
            String status=text(row,"status"),name=text(row,"title");
            String state=switch(tab){
                case 1->text(row,"direction").equals("incoming")?"Gelen":switch(status){
                    case "failed"->"Gönderilemedi";case "pending"->"Gönderim doğrulanamadı";default->"Gönderildi";};
                case 2->switch(status){
                    case "missed"->"Cevapsız";case "ended"->"Bitti";case "rejected"->"Reddedildi";
                    case "failed"->"Bağlanamadı";default->"Gelen arama";};
                default->text(row,"app");
            };
            var item=new Entry(tab,id,or(name,tab==2?"Gizli numara":TABS[tab]),text(row,"body"),state);
            item.address=text(row,"address");item.setTime(eventTime(row,"at"));
            pendingHistory.put(key,item);
        }
    }
    void completeSync(){
        if(!syncing)return;
        Map<String,Entry> merged=new LinkedHashMap<>();
        for(var item:list)merged.put(key(item),item);
        int added=0;
        for(var pair:pendingHistory.entrySet()){
            String k=pair.getKey();var next=pair.getValue();
            if(hidden.contains(k)||changedDuringSync.contains(k)||(next.tab==2&&next.id.equals(call)))continue;
            var previous=merged.get(k);
            if(previous==null)added++;
            else if(!previous.token.isEmpty())continue;
            merged.put(k,next);
        }
        list.clear();list.addAll(merged.values());sortByTime();beginSync(false);
        persist();render();
        info(added==0?"Geçmiş güncel.":added+" kayıt eşitlendi.");
    }
    void endSession(){
        beginSync(false);
        for(var item:list)item.token="";
        if(!target.isEmpty())cancelDraft();
    }

    void setupCode(){
        code.setHorizontalAlignment(JTextField.CENTER);
        code.setFont(new Font("Consolas",Font.BOLD,23));
        ((javax.swing.text.AbstractDocument)code.getDocument()).setDocumentFilter(new javax.swing.text.DocumentFilter(){
            @Override public void insertString(FilterBypass fb,int off,String text,javax.swing.text.AttributeSet a)throws javax.swing.text.BadLocationException{
                replace(fb,off,0,text,a);
            }
            @Override public void remove(FilterBypass fb,int off,int len)throws javax.swing.text.BadLocationException{
                replace(fb,off,len,"",null);
            }
            @Override public void replace(FilterBypass fb,int off,int len,String value,javax.swing.text.AttributeSet a)throws javax.swing.text.BadLocationException{
                String before=fb.getDocument().getText(0,fb.getDocument().getLength());
                String clean=(before.substring(0,off)+value+before.substring(off+len)).toUpperCase(Locale.ROOT).replaceAll("[^A-Z0-9]","");
                if(clean.length()>8)return;
                String display=clean.length()>4?clean.substring(0,4)+"-"+clean.substring(4):clean;
                fb.replace(0,before.length(),display,a);
                if(valid(clean)&&!busy&&profile==null)SwingUtilities.invokeLater(()->{
                    if(!busy&&profile==null&&code.getText().equals(display))connect();
                });
            }
        });
    }
    void cancelDraft(){
        if(target.isEmpty())return;
        target="";pkg="";body.setText("");number.setText("");number.setVisible(true);
        compose.setText("Yeni SMS");composePanel.setVisible(false);status(online);info("Bildirim artık yanıtlanamıyor.");
    }
    static Font displayFont(Font base,String text){
        if(base.canDisplayUpTo(text)<0)return base;
        for(String name:List.of("Segoe UI Symbol","Segoe UI Emoji","Dialog")){
            var font=new Font(name,base.getStyle(),base.getSize());
            if(font.canDisplayUpTo(text)<0)return font;
        }
        return base;
    }
    static void caption(JLabel label,String value,Font base){
        label.setFont(Emoji.spans(value).isEmpty()?displayFont(base,value):base);
        label.setText(value);
    }
    static JLabel label(String text,int size,boolean bold,Color color){
        JLabel l=new Emoji.Label();l.putClientProperty("html.disable",true);
        smooth(l);l.setForeground(color);caption(l,text,(bold?MEDIUM:UI).deriveFont((float)size));
        return l;
    }

    static JPanel stack(Component... items){
        JPanel p=panel(new GridBagLayout());
        int row=0;
        for(Component component:items)append(p,component,row++,row==1?0:5);
        return p;
    }
    static void append(JPanel parent,Component item,int row,int gap){
        GridBagConstraints c=new GridBagConstraints();c.gridx=0;c.gridy=row;c.weightx=1;
        c.insets=new Insets(gap,0,0,0);c.anchor=GridBagConstraints.WEST;c.fill=GridBagConstraints.HORIZONTAL;
        parent.add(item,c);
    }
    static JPanel bar(Component main,Component right){
        JPanel b=panel(new BorderLayout(10,0));b.add(main);b.add(right,BorderLayout.EAST);return b;
    }
    static JPanel line(Component... items){
        JPanel b=panel(new FlowLayout(FlowLayout.RIGHT,8,0));for(var c:items)b.add(c);return b;
    }
    static JPanel centered(Component c){
        JPanel p=panel(new GridBagLayout());p.add(c);return p;
    }
    static String or(String s,String fallback){return s==null||s.isBlank()?fallback:s;}
    void info(String text){
        if(storageIssue)text="Geçmiş kaydedilemiyor. Önceki kayıt dosyası korundu.";
        messages.stop();feedback.setText(text);feedback.setToolTipText(text);
        feedback.setVisible(!text.isBlank());if(!text.isBlank()&&!storageIssue)messages.restart();
        lower.setVisible(composePanel.isVisible()||feedback.isVisible());lower.revalidate();
    }
    boolean yes(String prompt){return confirm(frame,prompt,"Devam et");}
    void raise(){frame.setVisible(true);frame.setExtendedState(Frame.NORMAL);frame.toFront();frame.requestFocus();}
    void alert(String message){if(tray!=null&&!frame.isActive())tray.displayMessage("MirrorLine Plus",message,TrayIcon.MessageType.INFO);}
    void devices(){
        mic.setModel(new DefaultComboBoxModel<>(Conversation.devices(true)));
        output.setModel(new DefaultComboBoxModel<>(Conversation.devices(false)));
    }

    final JPanel pairingBox=box(new BorderLayout(14,14),CARD,OUTLINE,10,22,24);
    final JPanel savedBox=box(new BorderLayout(12,10),CARD,OUTLINE,9,18,18);
    final JLabel savedStatus=label("",14,false,SECOND);
    final JPanel settingsPage=panel(new BorderLayout());
    final JButton reconnect=action("Yeniden bağlan",null,STANDARD);
    final JLabel connectionCaption=label("",14,false,SECOND);
    final JButton connectHelp=action("Telefonu eşleştir","\uE8EA",PRIMARY);
    final JLabel art=new JLabel(new Art(94,1));
    final JPanel offlineStrip=box(new BorderLayout(15,0),CARD,OUTLINE,8,12,16);
    JPanel settings(){
        JLabel pairTitle=label("Telefonu eşleştir",20,true,TEXT);
        JLabel help=label("Telefonda Ayarlar → Windows bağlantısı bölümünü aç.",14,false,SECOND);
        JLabel help2=label("Kod oluştur’a dokun ve 8 karakteri buraya yaz.",14,false,SECOND);
        pairingBox.add(new JLabel(new Art(84,1)),BorderLayout.WEST);
        code.setColumns(10);
        JPanel fieldBar=bar(code,pair);
        pairingBox.add(stack(pairTitle,help,help2,Box.createVerticalStrut(5),fieldBar));
        savedBox.add(new JLabel(new Art(48,0)),BorderLayout.WEST);
        savedBox.add(stack(settingsName,savedStatus,hint));
        savedBox.add(centered(stack(reconnect,forget)),BorderLayout.EAST);
        var audio=box(new BorderLayout(12,12),CARD,OUTLINE,9,16,18);
        var audioHead=label("Görüşme sesi",16,true,TEXT);
        audioHead.setIcon(symbol("\uE767",19,TEXT));audioHead.setIconTextGap(12);
        audio.add(bar(audioHead,reload),BorderLayout.NORTH);
        var deviceLabels=panel(new GridLayout(2,1,0,10));
        deviceLabels.add(label("Mikrofon",14,false,TEXT));deviceLabels.add(label("Hoparlör veya kulaklık",14,false,TEXT));
        audio.add(deviceLabels,BorderLayout.WEST);
        var picks=panel(new GridLayout(2,1,0,10));picks.add(mic);picks.add(output);audio.add(picks);
        var preferences=box(new GridLayout(2,1,0,14),CARD,OUTLINE,9,18,18);
        preferences.add(ring);preferences.add(startup);
        append(audioPanel,pairingBox,0,0);append(audioPanel,savedBox,1,0);
        append(audioPanel,audio,2,14);append(audioPanel,preferences,3,14);
        settingsPage.add(audioPanel,BorderLayout.NORTH);
        return settingsPage;
    }
    void navigate(int index){
        tab=index;showLimit=80;
        if(tab!=4)search.setText("");
        if(tab==4)composePanel.setVisible(false);
        else if(!body.getText().isEmpty()||!number.getText().isEmpty()||!target.isEmpty())composePanel.setVisible(true);
        info("");render();scroller.getVerticalScrollBar().setValue(0);
        if(index==4&&profile==null)SwingUtilities.invokeLater(()->code.requestFocusInWindow());
    }
    MirrorLine(){
        frame.setIconImage(icon);setupCode();devices();
        picker(mic);picker(output);toggle(ring);toggle(startup);
        startup.setSelected(Files.exists(START));startup.setEnabled(Files.exists(SHORTCUT));
        startup.addActionListener(e->{
            try{
                if(startup.isSelected())Files.copy(SHORTCUT,START,StandardCopyOption.REPLACE_EXISTING);
                else Files.deleteIfExists(START);
            }catch(Exception x){startup.setSelected(Files.exists(START));info("Otomatik başlatma değiştirilemedi.");}
        });
        resize.setRepeats(false);messages.setRepeats(false);
        JPanel root=window();var rail=panel(new BorderLayout(0,0));
        rail.setBorder(new EmptyBorder(25,11,16,11));rail.setPreferredSize(new Dimension(248,500));
        root.add(rail,BorderLayout.WEST);
        JPanel device=panel(new BorderLayout(11,0));
        device.setBorder(new EmptyBorder(0,4,0,6));
        device.add(new JLabel(new Art(58,0)),BorderLayout.WEST);device.add(stack(phoneLabel,state));
        device.setCursor(Cursor.getPredefinedCursor(Cursor.HAND_CURSOR));
        device.addMouseListener(new MouseAdapter(){public void mouseClicked(MouseEvent e){navigate(4);}});
        device.setToolTipText("Bağlantı ayarları");
        JPanel navList=panel(new GridBagLayout());
        append(navList,device,0,0);append(navList,search,1,23);
        for(int i=0;i<TABS.length;i++){
            int k=i;tabs[i]=action(TABS[i],GLYPHS[i],NAV);
            tabs[i].addActionListener(e->navigate(k));
            if(i<4)append(navList,tabs[i],i+2,i==0?20:4);
            else rail.add(tabs[i],BorderLayout.SOUTH);
        }
        rail.add(navList,BorderLayout.NORTH);
        search.getDocument().addDocumentListener(new javax.swing.event.DocumentListener(){
            public void removeUpdate(javax.swing.event.DocumentEvent e){changed();}
            public void insertUpdate(javax.swing.event.DocumentEvent e){changed();}
            public void changedUpdate(javax.swing.event.DocumentEvent e){changed();}
            void changed(){showLimit=80;if(tab==4&&!search.getText().isBlank())tab=0;render();}
        });
        search.addActionListener(e->render());resetSearch.addActionListener(e->search.setText(""));
        JPanel backdrop=box(new BorderLayout(0,20),PANE,alpha(TEXT,14),10,26,30);
        JPanel inset=panel(new BorderLayout());inset.setBorder(new EmptyBorder(9,0,-12,-12));
        backdrop.setBorder(new EmptyBorder(24,30,34,41));inset.add(backdrop);root.add(inset);
        var head=bar(page,centered(fresh));
        var callIcon=new JLabel(symbol("\uE717",26,ACCENT));
        livePanel.add(callIcon,BorderLayout.WEST);
        livePanel.add(stack(phase,title));livePanel.add(centered(line(answer,mute,reject)),BorderLayout.EAST);
        livePanel.add(warn,BorderLayout.SOUTH);
        offlineStrip.add(connectionCaption);offlineStrip.add(connectHelp,BorderLayout.EAST);
        connectHelp.addActionListener(e->navigate(4));
        top.add(head,BorderLayout.NORTH);top.add(livePanel);top.add(offlineStrip,BorderLayout.SOUTH);
        backdrop.add(top,BorderLayout.NORTH);
        rows.setLayout(new BoxLayout(rows,BoxLayout.Y_AXIS));rows.setOpaque(false);
        scroller.getViewport().addComponentListener(new ComponentAdapter(){
            int previous;public void componentResized(ComponentEvent e){
                int width=e.getComponent().getWidth();if(width!=previous){previous=width;resize.restart();}
            }
        });
        var centerText=panel(new GridBagLayout());
        for(JLabel l:List.of(empty,emptyTitle,art))l.setHorizontalAlignment(SwingConstants.CENTER);
        append(centerText,art,0,0);append(centerText,emptyTitle,1,16);append(centerText,empty,2,6);
        append(centerText,centered(resetSearch),3,12);emptyPanel.add(centerText);
        history.add(scroller,"list");history.add(emptyPanel,"empty");
        feed.add(bar(section,clear),BorderLayout.NORTH);feed.add(history);
        settings=scroll(settings());content.add(feed);backdrop.add(content);
        dismiss.setToolTipText("Kapat");dismiss.getAccessibleContext().setAccessibleName("Kapat");
        composePanel.add(bar(compose,dismiss),BorderLayout.NORTH);
        input(body);
        body.getAccessibleContext().setAccessibleName("Mesaj");
        var messageField=new JPanel(new BorderLayout()){
            protected void paintComponent(Graphics surface){
                var g=pen(surface);drawInput(g,getWidth(),getHeight(),body.hasFocus());g.dispose();
            }
        };
        messageField.setOpaque(false);messageField.add(scroll(body));
        body.addFocusListener(new FocusAdapter(){
            public void focusLost(FocusEvent e){messageField.repaint();}
            public void focusGained(FocusEvent e){messageField.repaint();}
        });
        var inputRow=panel(new BorderLayout(10,8));inputRow.add(number,BorderLayout.NORTH);
        inputRow.add(messageField);inputRow.add(centered(sendButton),BorderLayout.EAST);
        composePanel.add(inputRow);composePanel.setVisible(false);
        feedback.setIcon(symbol("\uE946",14,SECOND));feedback.setIconTextGap(9);feedback.setVisible(false);
        lower.add(composePanel);lower.add(feedback,BorderLayout.SOUTH);lower.setVisible(false);
        backdrop.add(lower,BorderLayout.SOUTH);
        frame.setContentPane(root);frame.setMinimumSize(new Dimension(882,590));
        Rectangle bounds=GraphicsEnvironment.getLocalGraphicsEnvironment().getMaximumWindowBounds();
        frame.setSize(Math.min(1104,Math.max(882,bounds.width-40)),Math.min(754,Math.max(590,bounds.height-40)));
        frame.setLocationRelativeTo(null);frame.setDefaultCloseOperation(WindowConstants.DO_NOTHING_ON_CLOSE);
        frame.addWindowListener(new WindowAdapter(){public void windowClosing(WindowEvent e){
            if(tray!=null){frame.setVisible(false);alert("Aramalar için arka planda açık.");}else quit();
        }});
        frame.getRootPane().registerKeyboardAction(e->search.requestFocusInWindow(),
            KeyStroke.getKeyStroke(KeyEvent.VK_F,InputEvent.CTRL_DOWN_MASK),JComponent.WHEN_IN_FOCUSED_WINDOW);
        pair.addActionListener(e->connect());reconnect.addActionListener(e->connect());code.addActionListener(e->connect());
        forget.addActionListener(e->forget());reload.addActionListener(e->devices());
        fresh.addActionListener(e->draft(null));sendButton.addActionListener(e->sendMessage());
        dismiss.addActionListener(e->{
            if(!body.getText().isBlank()&&!yes("Bu taslak silinsin mi?"))return;
            body.setText("");target=pkg="";number.setText("");composePanel.setVisible(false);info("");
        });
        clear.addActionListener(e->clearLocal());
        loadMore.addActionListener(e->{showLimit+=80;render();});
        answer.addActionListener(e->answer());reject.addActionListener(e->end());
        mute.addActionListener(e->{if(talk!=null&&talk.live){talk.muted=!talk.muted;mute.setText(talk.muted?"Mikrofonu aç":"Sessize al");}});
        status(false);callPanel();render();
    }
    void status(boolean connected){
        online=connected;
        state.setText(online?"Bağlı":busy?"Bağlanıyor…":"Bağlı değil");
        state.setForeground(online?GREEN:SECOND);
        state.setIcon(new Icon(){
            public int getIconWidth(){return 10;}
            public int getIconHeight(){return 10;}
            public void paintIcon(Component c,Graphics surface,int x,int y){
                var g=pen(surface);g.setColor(online?GREEN:busy?ACCENT:FAINT);g.fillOval(x+1,y+1,8,8);g.dispose();
            }
        });state.setIconTextGap(6);
        pairingBox.setVisible(profile==null);savedBox.setVisible(profile!=null);
        pair.setEnabled(!busy);reconnect.setEnabled(!busy);reconnect.setText(online?"Bağlantıyı kes":"Yeniden bağlan");
        savedStatus.setText(online?"Bağlı":busy?"Bağlanıyor…":"Bağlı değil");
        code.setEditable(!busy);
        hint.setText(online?access==0?"Paylaşım kapalı":((access&1)!=0?"Aramalar    ":"")+((access&2)!=0?"SMS    ":"")+((access&4)!=0?"Bildirimler":""):"Eşleşme kayıtlı");
        if(profile==null)connectionCaption.setText("SMS, arama ve bildirimleri almak için telefonunu bağla.");
        else connectionCaption.setText(busy?"Telefon aranıyor…":"Telefon bağlantısı kesildi.");
        connectHelp.setText(profile==null?"Eşleştir":"Bağlantı ayarları");
        offlineStrip.setVisible(!online&&tab!=4&&call.isEmpty());
        sendButton.setEnabled(online&&(access&(target.isEmpty()?2:4))!=0);
        fresh.setEnabled(online&&(access&2)!=0);
        frame.revalidate();frame.repaint();
    }
    void tray(){
        if(!SystemTray.isSupported())return;
        try{
            PopupMenu menu=new PopupMenu();MenuItem open=new MenuItem("MirrorLine Plus"),exit=new MenuItem("Çıkış");
            open.addActionListener(e->raise());exit.addActionListener(e->quit());menu.add(open);menu.addSeparator();menu.add(exit);
            tray=new TrayIcon(icon,"MirrorLine Plus",menu);tray.setImageAutoSize(true);tray.addActionListener(e->raise());
            SystemTray.getSystemTray().add(tray);
        }catch(Exception e){tray=null;}
    }
    void connect(){
        if(busy)return;
        if(talk!=null){info("Önce görüşmeyi bitir.");return;}
        if(online){disconnect();info("Bilgisayar bağlantısı durduruldu.");return;}
        String full=code.getText().toUpperCase(Locale.ROOT).replace("-","");
        if(profile==null&&!valid(full)){info("Telefonda görünen 8 karakteri gir. I, O, 0 ve 1 kullanılmaz.");return;}
        disconnect();busy=true;status(false);
        info("Telefon yerel ağda aranıyor…");
        Peer p=new Peer(profile,profile==null?full:"");
        link=p;
        p.ready=welcome->SwingUtilities.invokeLater(()->{
            int bits=welcome.get("access").getAsInt();
            if(link!=p)return;
            boolean first=profile==null;
            busy=false;access=bits;profile=p.identity;code.setText("");
            if(first)openHistory();
            showName(text(welcome,"phoneName"));persist();
            beginSync(text(welcome,"history").equals("1"));status(true);
            if(first)navigate(0);
            render();
            info(syncing?"Geçmiş eşitleniyor…":"Geçmişi eşitlemek için telefondaki MirrorLine Plus’ı güncelle.");
        });
        p.offline=reason->SwingUtilities.invokeLater(()->{
            if(link!=p)return;
            busy=false;endSession();if(profile==null)code.selectAll();if(!call.isEmpty())finish("Bağlantı kesildi");status(false);render();info(reason);
        });
        p.onMessage=msg->SwingUtilities.invokeLater(()->{if(link==p)receive(msg);});
        p.start();
    }
    void disconnect(){
        if(link!=null)link.close();link=null;busy=false;endSession();
        if(!call.isEmpty())finish("Bağlantı kesildi");status(false);render();
    }
    void forget(){
        if(talk!=null){info("Önce görüşmeyi bitir.");return;}
        if(!yes("Bu telefonla eşleşme ve bilgisayarda kayıtlı tüm geçmişi kalıcı olarak silinsin mi? Telefonda da erişimi kaldırmalısın."))return;
        disconnect();
        try{
            if(historyStore!=null)historyStore.forget();
            else if(profile!=null)new History(profile,FILE.getParent()).forget();
            historyStore=null;Files.deleteIfExists(FILE);
        }catch(Exception e){info("Kayıt silinemedi.");return;}
        profile=null;list.clear();hidden.clear();storageIssue=false;deviceName="";showName("Telefon");body.setText("");number.setText("");target=pkg="";composePanel.setVisible(false);status(false);navigate(4);info("Yeni kod için SIM kartlı telefondan bilgisayarın erişimini kaldır.");
    }
    void quit(){
        if(talk!=null&&!yes("Ses aktarımı duracak. SIM araması telefonda sürebilir. Çıkılsın mı?"))return;
        clock.stop();disconnect();persist();
        if(historyStore!=null)try{historyStore.finish();}catch(Exception failure){
            if(!yes("Geçmiş kaydedilemedi. Yine de çıkılsın mı?")){historyStore=null;storageIssue=true;clock.start();info("");return;}
        }
        if(tray!=null)SystemTray.getSystemTray().remove(tray);frame.dispose();System.exit(0);
    }
    Entry find(String id){for(var entry:list)if(entry.id.equals(id))return entry;return null;}
    void add(Entry e){
        if(hidden.contains(key(e)))return;
        if(syncing)changedDuringSync.add(key(e));
        list.removeIf(old->old.tab==e.tab&&old.id.equals(e.id));list.add(0,e);
        sortByTime();persist();render();
    }

    boolean removable(Entry e){return !call.equals(e.id)&&!"Gönderiliyor".equals(e.status)&&!(e.tab==2&&e.status.equals("Yanıtlandı"));}
    List<Entry> deletable(){return list.stream().filter(e->(tab==0||tab==e.tab)&&removable(e)).toList();}
    void clearLocal(){
        var snapshot=deletable();
        if(snapshot.isEmpty())return;
        String kind=switch(tab){case 1->" SMS";case 2->" arama kaydı";case 3->" bildirim";default->" kayıt";};
        if(!confirm(frame,snapshot.size()+kind+" yalnızca bu bilgisayardaki MirrorLine geçmişinden silinecek. Devam edilsin mi?","Tümünü temizle"))return;
        if(!target.isEmpty()&&snapshot.stream().anyMatch(x->target.equals(x.token)))cancelDraft();
        forgetEntries(snapshot);
    }
    void removeRemote(JsonObject data,int category,String receipt){
        if(!data.has("ids")||!data.get("ids").isJsonArray())return;
        var ids=data.getAsJsonArray("ids");
        if(ids.size()>100)return;
        Set<String> removed=new HashSet<>();
        for(var value:ids)if(value.isJsonPrimitive()&&value.getAsJsonPrimitive().isString())removed.add(value.getAsString());
        if(!target.isEmpty()&&list.stream().anyMatch(e->e.tab==category&&removed.contains(e.id)&&target.equals(e.token)))cancelDraft();
        for(String id:removed){
            hidden.add(key(category,id));pendingHistory.remove(key(category,id));
        }
        list.removeIf(e->e.tab==category&&removed.contains(e.id)&&!e.id.equals(call));
        persist(receipt);render();
    }
    boolean matches(Entry e,String q){
        return (tab==0||tab==e.tab)&&(q.isEmpty()||(e.title+" "+e.address+" "+e.body+" "+e.status+" "+TABS[e.tab]).toLowerCase(TR).contains(q));
    }
    JPanel entry(Entry e){
        var tile=box(new BorderLayout(15,4),CARD,OUTLINE,8,14,17);
        Color color=e.tab==1?ACCENT:e.tab==2?(e.status.equals("Cevapsız")||e.status.equals("Reddedildi")?RED:GREEN):VIOLET;
        JPanel avatar=box(new GridBagLayout(),alpha(color,DARK?32:26),null,22,0,0);
        avatar.setPreferredSize(new Dimension(44,44));avatar.add(new JLabel(symbol(GLYPHS[e.tab],21,color)));
        var west=panel(new BorderLayout());west.add(avatar,BorderLayout.NORTH);tile.add(west,BorderLayout.WEST);
        var time=label(e.time.format(TIME),13,false,FAINT);
        var header=label(or(e.title,TABS[e.tab]),16,true,TEXT);
        header.setToolTipText(null);
        var text=panel(new BorderLayout(0,4));
        String meta=e.tab==3?e.status:e.tab==2?"Arama":TABS[e.tab];
        if(e.tab!=3&&!e.status.isEmpty())meta+="  ·  "+e.status;
        JPanel first=bar(header,time);
        text.add(first,BorderLayout.NORTH);
        JPanel more=panel(new BorderLayout(0,5));
        if(!e.body.isEmpty()){
            javax.swing.text.JTextComponent message;
            if(Emoji.spans(e.body).isEmpty()){
                var plain=new JTextArea(e.body);
                plain.setFont(displayFont(UI,e.body));plain.setLineWrap(true);plain.setWrapStyleWord(true);
                message=plain;
            }else{
                var rich=new Emoji.Pane();
                rich.setBorder(null);rich.setFont(UI);rich.setForeground(TEXT);rich.setText(e.body);
                rich.decorate();message=rich;
            }
            message.setForeground(TEXT);message.setEditable(false);message.setOpaque(false);
            message.setMargin(new Insets(0,0,0,0));
            message.setSelectionColor(ACCENT);message.setSelectedTextColor(ON_ACCENT);smooth(message);
            int width=Math.max(260,scroller.getViewport().getWidth()-101);
            message.setSize(width,Short.MAX_VALUE);more.add(message,BorderLayout.NORTH);
        }
        if(!meta.isEmpty()){
            var details=label(meta,14,false,e.tab==2&&color.equals(RED)?RED:SECOND);
            more.add(details);
        }
        text.add(more);
        tile.add(text);
        boolean reply=e.tab==1&&!e.address.isBlank()||e.tab==3&&!e.token.isEmpty();
        if(reply){
            JButton respond=action("Yanıtla","\uE97A",STANDARD);
            respond.setEnabled(online&&(access&(e.tab==1?2:4))!=0);
            respond.addActionListener(event->draft(e));
            first.remove(time);
            JPanel tools=panel(new BorderLayout(0,6));tools.add(time,BorderLayout.NORTH);
            time.setHorizontalAlignment(SwingConstants.RIGHT);tools.add(respond,BorderLayout.SOUTH);
            tile.add(tools,BorderLayout.EAST);
            for(Component c:more.getComponents())if(c instanceof javax.swing.text.JTextComponent a)
                a.setSize(Math.max(220,scroller.getViewport().getWidth()-118-tools.getPreferredSize().width),Short.MAX_VALUE);
        }
        return tile;
    }
    void listItem(JComponent item,int gap){
        if(gap!=0)rows.add(Box.createVerticalStrut(gap));
        item.setAlignmentX(0f);item.setMaximumSize(new Dimension(Short.MAX_VALUE,item.getPreferredSize().height));rows.add(item);
    }
    void render(){
        rows.removeAll();
        for(int i=0;i<tabs.length;i++)tabs[i].setSelected(i==tab);
        page.setText(TABS[tab]);fresh.setVisible(tab!=4);
        offlineStrip.setVisible(!online&&tab!=4&&call.isEmpty());
        if(tab==4){
            if(settings.getParent()!=content){content.removeAll();content.add(settings);}
            content.revalidate();content.repaint();return;
        }
        if(feed.getParent()!=content){content.removeAll();content.add(feed);}
        boolean missing=online&&tab!=0&&(access&(tab==1?2:tab==2?1:4))==0;
        String query=search.getText().trim().toLowerCase(TR);
        var visible=list.stream().filter(e->matches(e,query)).toList();
        boolean found=!visible.isEmpty();
        clear.setText("Tümünü temizle");
        clear.setVisible(query.isEmpty()&&(found||tab!=0));
        clear.setEnabled(!deletable().isEmpty());
        String heading=switch(tab){case 1->"Mesajlar";case 2->"Arama geçmişi";case 3->"Son bildirimler";default->"Son etkinlikler";};
        section.setText(!query.isEmpty()?"Arama sonuçları ("+visible.size()+")":(found||tab!=0)?heading:"");
        LocalDate prev=LocalDate.now();
        int displayed=0;
        for(var e:visible){
            if(displayed++>=showLimit)break;
            LocalDate day=e.time.toLocalDate();
            if(!day.equals(prev)){
                String date=day.equals(LocalDate.now().minusDays(1))?"Dün":day.format(DateTimeFormatter.ofPattern("d MMMM yyyy",TR));
                var l=label(date,15,true,SECOND);l.setBorder(new EmptyBorder(9,0,7,0));listItem(l,6);prev=day;
            }
            listItem(entry(e),rows.getComponentCount()==0?0:5);
        }
        if(visible.size()>showLimit)listItem(centered(loadMore),12);
        emptyTitle.setText(!query.isEmpty()?"Sonuç bulunamadı":missing?"Paylaşım kapalı":switch(tab){
            case 1->"Henüz mesaj yok";case 2->"Henüz arama yok";case 3->"Henüz bildirim yok";default->online?"Telefonun bağlandı":"Etkinlik geçmişi boş";});
        String note=switch(tab){case 1->"Yeni SMS’ler burada görünür.";case 2->"Gelen ve cevapsız aramalar burada görünür.";
            case 3->"Seçtiğin uygulamaların bildirimleri burada görünür.";default->"Yeni aramalar, SMS ve bildirimler burada görünecek.";};
        if(missing)note="Telefonda Windows bağlantısı bölümünden "+switch(tab){case 3->"bildirimleri";case 2->"aramaları";default->"SMS’i";}+" aç.";
        empty.setText(!query.isEmpty()?"Başka bir ad, sözcük veya numara dene.":note);
        resetSearch.setVisible(!query.isEmpty());
        ((CardLayout)history.getLayout()).show(history,found?"list":"empty");
        rows.revalidate();rows.repaint();content.revalidate();content.repaint();
    }
    void draft(Entry e){
        if(!body.getText().isBlank()&&!yes("Mevcut taslağı temizlemek istiyor musun?"))return;
        if(tab==4)navigate(1);
        composePanel.setVisible(true);lower.setVisible(true);info("");
        body.setText("");target=e==null?"":e.token;pkg=e==null?"":e.pkg;
        number.setText(e==null?"":e.address);number.setVisible(target.isEmpty());
        caption(compose,e==null?"Yeni SMS":"Yanıtla   ·   "+e.title,MEDIUM.deriveFont(17f));
        status(online);(e==null?number:body).requestFocusInWindow();
    }
    void sendMessage(){
        String address=number.getText().replaceAll("[()\\s-]",""),message=body.getText().strip();
        String id=UUID.randomUUID().toString(),original=target;
        if(!online||message.isEmpty()||message.length()>1600){info("Mesaj 1 ile 1600 karakter arasında olmalı.");return;}
        if(original.isEmpty()&&!address.matches("\\+?[0-9]{3,15}")){info("Alıcının numarasını kontrol et.");return;}
        if(original.isEmpty()&&!yes(address+" numarasına SIM hattından SMS gönderilsin mi? Operatör ücreti uygulanabilir."))return;
        if(!online||link==null||!target.equals(original))return;
        boolean sms=original.isEmpty();
        if(!link.submit(sms?json("op","sms","address",address,"text",message,"id",id):
                json("op","reply","packageName",pkg,"target",original,"text",message,"id",id))){
            info("Bağlantı kurulamadı. Mesaj otomatik tekrar gönderilmeyecek.");return;
        }
        Entry item=new Entry(sms?1:3,id,sms?address:"Yanıt",message,"Gönderiliyor");item.address=address;
        body.setText("");composePanel.setVisible(false);target=pkg="";number.setText("");add(item);info("Yanıt bekleniyor…");
        javax.swing.Timer timeout=new javax.swing.Timer(30000,event->{
            if(item.status.equals("Gönderiliyor")){item.status="Gönderim doğrulanamadı";persist();render();}
        });timeout.setRepeats(false);timeout.start();
    }
    void receive(JsonObject root){
        if(!root.has("data")||!root.get("data").isJsonObject())return;
        JsonObject data=root.getAsJsonObject("data");String type=text(root,"type"),id=text(data,"id"),
            status=text(data,"status"),name=text(data,"contact_name"),address=text(data,"address");
        Entry old=find(id);
        if(syncing&&old!=null)changedDuringSync.add(key(old));
        switch(type){
            case "call_history" -> stageHistory(data,2);
            case "sms_history" -> stageHistory(data,1);
            case "notification_history" -> stageHistory(data,3);
            case "history_done" -> completeSync();
            case "history_failed" -> {beginSync(false);info("Geçmiş tamamlanamadı. Bağlantı yenilendiğinde tekrar denenecek.");}
            case "sms_copy","sms_incoming" -> {
                boolean incoming=type.equals("sms_incoming");
                var item=new Entry(1,id,or(name,address),text(data,"body"),incoming?"Gelen":status.equals("sent")?"Telefondan gönderildi":"Gönderilemedi");
                item.address=address;item.setTime(eventTime(data,"timestamp"));add(item);if(incoming&&!hidden.contains(key(item)))alert("Yeni SMS geldi.");
            }
            case "sms_status","notification_result" -> {
                boolean ok=status.equals("sent")||text(data,"ok").equals("true");
                if(old!=null){old.status=ok?"Telefona iletildi":"Gönderilemedi";info(old.status);persist();render();}
            }
            case "notification_mirrored" -> {
                var item=new Entry(3,or(id,text(data,"packageName")+"."+text(data,"nativeId")),or(text(data,"title"),text(data,"appName")),
                    text(data,"text"),text(data,"appName"));
                item.token=text(data,"replyToken");item.pkg=text(data,"packageName");item.setTime(eventTime(data,"timestamp"));add(item);if(!hidden.contains(key(item)))alert("Yeni uygulama bildirimi.");
            }
            case "notification_delete" -> removeRemote(data,3,text(root,"receipt"));
            case "sms_delete" -> removeRemote(data,1,text(root,"receipt"));
            case "call_delete" -> removeRemote(data,2,text(root,"receipt"));
            case "notification_removed" -> {
                String token=text(data,"token");
                if(token.isEmpty())return;
                for(var item:list)if(item.token.equals(token)){item.token="";item.status="Kapatıldı";}
                if(target.equals(token))cancelDraft();
                persist();render();
            }
            case "call_incoming" -> {
                if(id.isEmpty()||call.equals(id)||talk!=null)return;
                call=id;caller=or(name,or(text(data,"number"),"Gizli numara"));ending=false;
                ringing=System.nanoTime();var current=new Entry(2,id,caller,"","Çalıyor");current.setTime(eventTime(data,"timestamp"));add(current);
                callPanel();raise();frame.setAlwaysOnTop(true);frame.setAlwaysOnTop(false);tick();alert("Gelen SIM araması");
            }
            case "call_info" -> {
                String n=or(name,text(data,"number"));
                if(!n.isEmpty()&&old!=null){old.title=n;if(call.equals(id))caller=n;callPanel();persist();render();}
            }
            case "call_status" -> {
                String title=switch(status){case "answered" -> "Yanıtlandı";case "missed"->"Cevapsız";case "rejected"->"Reddedildi";default->"Bitti";};
                if(call.equals(id)&&(!status.equals("answered")||talk==null))finish(title);
                // A second device may have answered the call. Keep it protected until ENDED.
                if(old!=null){old.status=title;persist();render();}
            }
            case "call_result" -> {
                if(call.equals(id)&&!text(data,"ok").equals("true")){
                    ending=false;if(talk!=null&&!talk.live){talk.close();talk=null;}
                    callPanel();info("İstek kabul edilmedi. Aramayı ve Shizuku iznini kontrol et.");
                }
            }
        }
    }
    void callPanel(){
        boolean live=talk!=null&&talk.live,rings=!call.isEmpty()&&talk==null;
        livePanel.setVisible(!call.isEmpty());
        offlineStrip.setVisible(!online&&tab!=4&&call.isEmpty());
        phase.setText(call.isEmpty()?"ARAMALAR":rings?"GELEN SIM ARAMASI":live?"GÖRÜŞME":"BAĞLANIYOR");
        caption(title,call.isEmpty()?"Gelen arama yok":caller,MEDIUM.deriveFont(21f));
        answer.setVisible(rings);mute.setVisible(live);reject.setVisible(rings||live);reject.setText(live?"Aramayı bitir":"Reddet");
        answer.setEnabled(!ending);reject.setEnabled(!ending);mute.setEnabled(!ending);if(!live)warn.setVisible(false);
        mic.setEnabled(talk==null);output.setEnabled(talk==null);reload.setEnabled(talk==null);frame.revalidate();frame.repaint();
    }
    void tick(){
        long now=System.nanoTime();
        if(talk!=null&&talk.live&&start!=0){
            long sec=TimeUnit.NANOSECONDS.toSeconds(now-start);
            phase.setText(String.format(Locale.ROOT,"GÖRÜŞME    %02d:%02d",sec/60,sec%60));
        }else if(!call.isEmpty()&&talk==null){
            if(now-ringing>90_000_000_000L){finish("Süre doldu");return;}
            if(!ending&&ring.isSelected()&&(lastRing==0||now-lastRing>2_500_000_000L)){Toolkit.getDefaultToolkit().beep();lastRing=now;}
        }
    }
    void answer(){
        if(call.isEmpty()||!online||talk!=null||ending)return;
        var session=new Conversation(profile,call,(Conversation.Device)mic.getSelectedItem(),(Conversation.Device)output.getSelectedItem());
        talk=session;mute.setText("Sessize al");callPanel();
        session.connected=exclusive->SwingUtilities.invokeLater(()->{
            if(session!=talk)return;
            start=System.nanoTime();callPanel();warn.setVisible(!exclusive);
            info(exclusive?"Görüşme bilgisayarda.":"Paylaşımlı ses etkin. SIM telefonunun mikrofonu ve ahizesi de açık kalabilir.");
        });
        session.done=reason->SwingUtilities.invokeLater(()->{
            if(session!=talk)return;
            talk=null;if(start!=0)finish("Ses oturumu kapandı");else callPanel();info(reason);
        });
        session.start();
    }
    void end(){
        if(ending||!online||call.isEmpty())return;
        if(talk!=null){if(talk.live){ending=true;talk.hangup();callPanel();}return;}
        ending=link.submit(json("op","reject","id",call));callPanel();
    }
    void finish(String status){
        var old=find(call);if(old!=null)old.status=status;
        if(talk!=null)talk.close();
        talk=null;call="";ending=false;start=lastRing=0;callPanel();persist();render();
    }
    void launch(String[] args){
        tray();clock.start();
        try{profile=Peer.load();}catch(Exception e){info("Windows eşleşmesi okunamadı. SIM kartlı telefonda erişimi kaldırıp yeniden eşleştir.");}
        if(profile!=null){openHistory();render();connect();}else navigate(4);
        frame.setVisible(true);
        if(profile==null)code.requestFocusInWindow();
    }
    static FileChannel lock;
    static FileLock single;
    public static void main(String[] args)throws Exception{
        UIManager.setLookAndFeel(UIManager.getSystemLookAndFeelClassName());
        install();
        if(args.length>0&&args[0].equals("--check")){Check.run();return;}
        Files.createDirectories(FILE.getParent());
        lock=FileChannel.open(FILE.resolveSibling("desktop.lock"),StandardOpenOption.CREATE,StandardOpenOption.WRITE);
        single=lock.tryLock();
        if(single==null){JOptionPane.showMessageDialog(null,"MirrorLine Plus açık. Saatin yanındaki uygulama simgesine çift tıkla.");return;}
        SwingUtilities.invokeLater(()->new MirrorLine().launch(args));
    }
}

package io.github.yildizib.mirrorline.voice;

import android.app.Activity;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.graphics.drawable.*;
import android.media.AudioManager;
import android.os.*;
import android.text.TextUtils;
import android.view.*;
import android.widget.*;
import java.util.Locale;

/** Private, call-scoped surface. It never dismisses the device keyguard. */
public final class CallScreen extends Activity {
    private static final int WHITE=0xffffffff, SOFT=0xffcedaee, MINT=0xff9cf0d4,
            GREEN=0xff30bb62, RED=0xffef413c, DARK=0xff101b31, GLASS=0x36ffffff;
    private final Handler main=new Handler(Looper.getMainLooper());
    private String id;
    private boolean pendingAnswer, resumed, compact;
    private int state=-1;
    private TextView name,status,initial,caption,summary;
    private LinearLayout screen,actions;
    private Action mute,speaker;
    private AudioManager audio;
    private PowerManager.WakeLock near;
    private final AudioManager.OnCommunicationDeviceChangedListener route=device -> {
        if(resumed) drawState();
    };
    private final Runnable tick=new Runnable(){
        public void run(){ if(resumed && !isFinishing()){drawState();main.postDelayed(this,250);} }
    };

    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        setShowWhenLocked(true);
        setTurnScreenOn(true);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        getWindow().setDecorFitsSystemWindows(false);
        audio=getSystemService(AudioManager.class);
        PowerManager pm=getSystemService(PowerManager.class);
        if(pm.isWakeLockLevelSupported(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK))
            near=pm.newWakeLock(PowerManager.PROXIMITY_SCREEN_OFF_WAKE_LOCK,"MirrorLine:Proximity");
        accept(getIntent(),saved==null);
    }
    @Override protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);setIntent(intent);accept(intent,true);
    }
    private void accept(Intent intent,boolean action) {
        String next=intent.getStringExtra("call");
        if(next==null || !Voice.available() || (!Voice.isPending(next)&&Voice.phone(next)==null)) {
            if(id==null)finishAndRemoveTask();
            return;
        }
        if(!next.equals(id)) {id=next;state=-1;build();}
        pendingAnswer=action && "answer".equals(intent.getAction()) && Voice.isPending(id);
        if(resumed) respondIfNeeded();
    }
    @Override protected void onResume(){
        super.onResume();resumed=true;
        if(id==null || isFinishing())return;
        audio.addOnCommunicationDeviceChangedListener(getMainExecutor(),route);
        main.post(tick);
        respondIfNeeded();
    }
    @Override protected void onPause(){
        resumed=false;main.removeCallbacks(tick);
        try {audio.removeOnCommunicationDeviceChangedListener(route);} catch(RuntimeException ignored){}
        proximity(false);super.onPause();
    }
    private void proximity(boolean use) {
        if(near==null)return;
        try {
            if(use && !near.isHeld())near.acquire();
            if(!use && near.isHeld())near.release();
        } catch(RuntimeException ignored){}
    }
    private void respondIfNeeded() {
        if(!pendingAnswer)return;
        pendingAnswer=false;
        answer();
    }
    private void answer() {
        if(!Voice.isPending(id)||Voice.answering(id))return;
        if(!Voice.permitted(Voice.MIC)){
            requestPermissions(new String[]{Voice.MIC},45);return;
        }
        if(!Voice.answer(id))toast("Aramaya bağlanılamadı.");
        drawState();
    }
    @Override public void onRequestPermissionsResult(int request,String[] permissions,int[] grants){
        super.onRequestPermissionsResult(request,permissions,grants);
        if(request==45){
            if(grants.length>0 && grants[0]==PackageManager.PERMISSION_GRANTED){
                pendingAnswer=true;
                if(resumed)respondIfNeeded();
            } else toast("Konuşmak için mikrofon izni gerekli.");
        }
    }
    private void toast(String text) {Toast.makeText(this,text,Toast.LENGTH_SHORT).show();}
    private void drawState(){
        if(id==null || isFinishing())return;
        Session s=Voice.phone(id);
        if(s==null && !Voice.isPending(id)){finishAndRemoveTask();return;}
        int next=s!=null && s.live?2:s!=null || Voice.answering(id)?1:0;
        if(next!=state) {
            state=next;actions.removeAllViews();
            if(state==0) {
                getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                addRinging();
            } else {
                getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
                if(state==2)addControls();
                else actions.addView(label("Ses bağlantısı hazırlanıyor…",15,SOFT,false));
            }
        }
        String title=Voice.name(id);
        if(title==null || title.trim().isEmpty())title="Bilinmeyen numara";
        if(!TextUtils.equals(name.getText(),title)) {
            name.setText(title);
            int cp=title.codePointAt(0);
            initial.setText(Character.isLetter(cp)?new String(Character.toChars(cp)).toUpperCase(Locale.forLanguageTag("tr")):"#");
        }
        if(state==2 && s!=null){
            if(s.isEnding()){
                caption.setText("Arama bitiriliyor…");
                mute.setEnabled(false);
                speaker.setEnabled(false);
                proximity(false);
                return;
            }
            boolean loud=s.speakerActive();
            mute.choose(s.muted,s.muted?"Mikrofonu aç":"Sessize al");
            speaker.choose(loud,loud?"Ahizeye geç":"Hoparlör");
            long t=Math.max(0,(SystemClock.elapsedRealtime()-s.started)/1000);
            status.setText(t>=3600?String.format(Locale.ROOT,"%d:%02d:%02d",t/3600,(t/60)%60,t%60)
                    :String.format(Locale.ROOT,"%02d:%02d",t/60,t%60));
            caption.setText(s.muted?"Mikrofon kapalı":loud?"Hoparlör açık":"Görüşme sürüyor");
            caption.setTextColor(s.muted?0xffffcc93:MINT);
            summary.setText(s.redirected?"Wi-Fi üzerinden yönlendirildi":
                    "Android mikrofonu ve ahizesi açık kalabilir");
            summary.setTextColor(s.redirected?SOFT:0xffffc895);
            proximity(!loud);
        } else {
            proximity(false);
            status.setText(state==0?"Gelen arama":"Bağlanıyor…");
            caption.setTextColor(MINT);
            caption.setText("SIM araması");
            summary.setText("Wi-Fi üzerinden");
        }
    }
    private void addRinging(){
        LinearLayout row=row();
        row.addView(new Action(Glyph.END,"Reddet",RED,WHITE,() -> {
            Voice.decline(id);drawState();
        }),weight());
        row.addView(new Action(Glyph.ANSWER,"Yanıtla",GREEN,WHITE,this::answer),weight());
        actions.addView(row,wide(-2));
    }
    private void addControls(){
        LinearLayout row=row();
        mute=new Action(Glyph.MIC,"Sessize al",GLASS,WHITE,() -> {
            if(!Voice.mute(id))toast("Mikrofon değiştirilemedi.");
            drawState();
        });
        speaker=new Action(Glyph.SPEAKER,"Hoparlör",GLASS,WHITE,() -> {
            if(!Voice.loud(id))toast("Ses çıkışı seçilemedi.");
            drawState();
        });
        row.addView(mute,weight());row.addView(speaker,weight());
        actions.addView(row,wide(-2));
        LinearLayout.LayoutParams p=wide(-2);p.topMargin=dp(compact?12:32);
        actions.addView(new Action(Glyph.END,"Aramayı bitir",RED,WHITE,() -> Voice.control(id,true)),p);
    }
    private void build(){
        compact=getResources().getConfiguration().screenHeightDp<670;
        ScrollView root=new ScrollView(this);
        root.setFillViewport(true);
        root.setBackground(new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                new int[]{0xff365b8c,0xff233b61,0xff10192e}));
        root.setOnApplyWindowInsetsListener((v,i) -> {
            Insets pad=i.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout());
            v.setPadding(pad.left,pad.top,pad.right,pad.bottom);return WindowInsets.CONSUMED;
        });
        screen=column();
        screen.setPadding(dp(18),dp(compact?16:30),dp(18),dp(compact?20:36));
        root.addView(screen);
        TextView brand=label("MirrorLine+",16,WHITE,true);
        brand.setLetterSpacing(-.02f);
        screen.addView(brand,wide(-2));
        gap(.55f);
        caption=label("",15,MINT,true);screen.addView(caption,wide(-2));
        name=label("",compact?29:36,WHITE,true);
        name.setMaxLines(2);name.setEllipsize(TextUtils.TruncateAt.END);
        name.setPadding(0,dp(9),0,dp(6));
        screen.addView(name,wide(-2));
        status=label("",18,SOFT,false);status.setFontFeatureSettings("tnum");
        screen.addView(status,wide(-2));
        gap(.60f);
        int size=dp(compact?92:120);
        FrameLayout halo=new FrameLayout(this);
        halo.setBackground(round(0x12ffffff));
        FrameLayout middle=new FrameLayout(this);middle.setBackground(round(0x20ffffff));
        halo.addView(middle,new FrameLayout.LayoutParams(size+dp(18),size+dp(18),Gravity.CENTER));
        initial=label("",compact?38:55,WHITE,true);
        initial.setBackground(gradient());
        middle.addView(initial,new FrameLayout.LayoutParams(size,size,Gravity.CENTER));
        screen.addView(halo,new LinearLayout.LayoutParams(size+dp(40),size+dp(40)));
        summary=label("",14,SOFT,false);summary.setPadding(0,dp(14),0,0);
        screen.addView(summary,wide(-2));
        gap(1.35f);
        actions=column();screen.addView(actions,wide(-2));
        setContentView(root);
    }
    private GradientDrawable gradient(){
        GradientDrawable d=new GradientDrawable(GradientDrawable.Orientation.TL_BR,
                new int[]{0xff91baff,0xff466fbe});
        d.setShape(GradientDrawable.OVAL);return d;
    }
    private GradientDrawable round(int c) {
        GradientDrawable d=new GradientDrawable();d.setShape(GradientDrawable.OVAL);d.setColor(c);return d;
    }
    private int dp(int d){return Math.round(d*getResources().getDisplayMetrics().density);}
    private LinearLayout.LayoutParams wide(int height){return new LinearLayout.LayoutParams(-1,height);}
    private LinearLayout.LayoutParams weight(){return new LinearLayout.LayoutParams(0,-2,1);}
    private LinearLayout column(){
        LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.VERTICAL);l.setGravity(Gravity.CENTER_HORIZONTAL);
        return l;
    }
    private LinearLayout row(){LinearLayout l=new LinearLayout(this);l.setGravity(Gravity.CENTER);return l;}
    private void gap(float weight){screen.addView(new Space(this),new LinearLayout.LayoutParams(-1,dp(15),weight));}
    private TextView label(String text,int sp,int color,boolean strong){
        TextView v=new TextView(this);v.setText(text);v.setTextColor(color);v.setTextSize(sp);
        v.setGravity(Gravity.CENTER);v.setIncludeFontPadding(false);
        if(strong)v.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));
        return v;
    }
    private final class Action extends LinearLayout {
        final TextView text;
        final Glyph glyph;
        final int base,ink;
        boolean chosen;
        Action(int kind,String title,int bg,int fg,Runnable run){
            super(CallScreen.this);
            setOrientation(VERTICAL);setGravity(Gravity.CENTER);
            base=bg;ink=fg;
            glyph=new Glyph(getContext(),kind);
            int size=dp((kind==Glyph.ANSWER||kind==Glyph.END)?(compact?66:78):(compact?54:66));
            addView(glyph,new LayoutParams(size,size));
            text=label(title,14,WHITE,true);
            text.setPadding(dp(3),dp(10),dp(3),dp(3));
            addView(text);
            setFocusable(true);setClickable(true);setFilterTouchesWhenObscured(true);
            setOnClickListener(v -> run.run());drawButton(title);
        }
        void choose(boolean select,String title) {
            if(select==chosen && TextUtils.equals(text.getText(),title))return;
            chosen=select;drawButton(title);
        }
        private void drawButton(String title){
            setSelected(chosen);setContentDescription(title);
            text.setText(title);glyph.active=chosen;glyph.color=chosen?DARK:ink;
            glyph.setBackground(round(chosen?WHITE:base));glyph.invalidate();
        }
        @Override public void setPressed(boolean pressed){super.setPressed(pressed);setAlpha(pressed?.64f:1f);}
    }
    private static final class Glyph extends View {
        static final int ANSWER=1,END=2,MIC=3,SPEAKER=4;
        final int kind;
        int color;boolean active;
        final Paint pen=new Paint(Paint.ANTI_ALIAS_FLAG);
        final Path receiver=new Path(),speaker=new Path();
        Glyph(Context c,int k){
            super(c);kind=k;
            pen.setStrokeCap(Paint.Cap.ROUND);pen.setStrokeJoin(Paint.Join.ROUND);
            receiver.moveTo(3,18);receiver.quadTo(1,18,1,16);receiver.lineTo(1,12);
            receiver.cubicTo(3,4,29,4,31,12);receiver.lineTo(31,16);receiver.quadTo(31,18,29,18);
            receiver.lineTo(24,18);receiver.quadTo(22,18,22,16);receiver.lineTo(22,13);
            receiver.quadTo(16,10,10,13);receiver.lineTo(10,16);receiver.quadTo(10,18,8,18);
            receiver.close();
            speaker.moveTo(3,12);speaker.lineTo(9,12);speaker.lineTo(16,6);speaker.lineTo(16,26);
            speaker.lineTo(9,20);speaker.lineTo(3,20);speaker.close();
        }
        @Override protected void onDraw(Canvas c){
            super.onDraw(c);
            float k=getWidth()/64f;c.translate(getWidth()/2f,getHeight()/2f);c.scale(k,k);c.translate(-16,-16);
            pen.setColor(color);pen.setStyle(Paint.Style.FILL);pen.setStrokeWidth(2.6f);
            if(kind==ANSWER||kind==END){
                if(kind==ANSWER)c.rotate(-135,16,16);
                c.translate(0,4);c.drawPath(receiver,pen);
            } else if(kind==SPEAKER){
                c.drawPath(speaker,pen);pen.setStyle(Paint.Style.STROKE);
                c.drawArc(12,9,23,23,-52,104,false,pen);
                c.drawArc(7,4,29,28,-49,98,false,pen);
            } else {
                c.drawRoundRect(11,2,21,20,5,5,pen);
                pen.setStyle(Paint.Style.STROKE);
                c.drawArc(6,5,26,25,0,180,false,pen);c.drawLine(16,25,16,29,pen);
                if(active){
                    pen.setColor(WHITE);pen.setStrokeWidth(6);c.drawLine(4,4,28,28,pen);
                    pen.setColor(color);pen.setStrokeWidth(2.8f);c.drawLine(4,4,28,28,pen);
                }
            }
        }
    }
}

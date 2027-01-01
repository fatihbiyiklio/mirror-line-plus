package io.github.yildizib.mirrorline.voice;

import android.content.*;
public final class VoiceAction extends BroadcastReceiver {
    @Override public void onReceive(Context ctx,Intent i) {
        if(!Voice.available())return;
        String id=i.getStringExtra("call");
        if("decline".equals(i.getAction()))Voice.decline(id);
        else if("mute".equals(i.getAction()))Voice.mute(id);
        else if("stop".equals(i.getAction()) || "end".equals(i.getAction()))
            Voice.control(id,"end".equals(i.getAction()));
    }
}

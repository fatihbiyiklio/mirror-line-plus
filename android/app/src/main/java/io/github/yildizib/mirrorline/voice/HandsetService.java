package io.github.yildizib.mirrorline.voice;

import android.app.Service;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.IBinder;

// Started directly by an immutable Answer notification action or a visible UI gesture.
public final class HandsetService extends Service {
    @Override public IBinder onBind(Intent i){return null;}
    @Override public int onStartCommand(Intent i,int flags,int startId){
        String id=i==null?null:i.getStringExtra("call");
        if(!Voice.available() || !Voice.isPending(id)) {
            if(!Voice.available() || !attached)stopSelfResult(startId);
            return START_NOT_STICKY;
        }
        if(!Voice.permitted(Voice.MIC)||!Voice.visible()){
            Voice.info("Önce MirrorLine ayarlarında mikrofon ve bildirim iznini ver.");
            stopSelfResult(startId);
            return START_NOT_STICKY;
        }
        try {
            startForeground(Voice.ACTIVE,Voice.progress(id,"SIM kartlı telefona bağlanıyor",false,true),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE);
            attached=true;
            Voice.handset(this,id);
        } catch(RuntimeException e) {
            Voice.info("Ses hizmeti başlayamadı. MirrorLine’ı açıp mikrofon iznini kontrol et.");
            stopSelfResult(startId);
        }
        return START_NOT_STICKY;
    }
    private boolean attached;
    @Override public void onDestroy(){ Voice.serviceGone(this);super.onDestroy(); }
}

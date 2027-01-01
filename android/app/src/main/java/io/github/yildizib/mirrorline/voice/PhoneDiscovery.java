package io.github.yildizib.mirrorline.voice;

import android.content.Context;
import android.net.nsd.NsdManager;
import android.net.nsd.NsdServiceInfo;

/** Discovery carries no name, credential or phone data. TLS pinning is mandatory. */
final class PhoneDiscovery {
    private NsdManager manager;
    private NsdManager.RegistrationListener listener;

    void start(Context app,int port) {
        stop();
        try {
            manager=app.getSystemService(NsdManager.class);
            NsdServiceInfo service=new NsdServiceInfo();
            service.setServiceName("MirrorLine");
            service.setServiceType("_mirrorline._tcp.");
            service.setPort(port);
            listener=new NsdManager.RegistrationListener() {
                public void onRegistrationFailed(NsdServiceInfo s,int error){}
                public void onUnregistrationFailed(NsdServiceInfo s,int error){}
                public void onServiceRegistered(NsdServiceInfo s){}
                public void onServiceUnregistered(NsdServiceInfo s){}
            };
            manager.registerService(service,NsdManager.PROTOCOL_DNS_SD,listener);
        } catch(RuntimeException unavailable) { listener=null; }
    }

    void stop(){
        if(listener!=null)try{manager.unregisterService(listener);}catch(RuntimeException ignored){}
        listener=null;
    }
}

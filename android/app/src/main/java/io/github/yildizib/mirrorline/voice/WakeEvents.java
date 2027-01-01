package io.github.yildizib.mirrorline.voice;

import java.util.LinkedHashMap;
import java.util.Map;

/** Short-lived receipts, addressed by opaque BLE nonces. Accessed under the endpoint lock. */
final class WakeEvents {
    static final long MAX_AGE_MS=20000;
    static final class Event {
        final String kind,id;
        final int grant;
        final long at;
        Event(String kind,String id,int grant,long at){
            this.kind=kind;this.id=id;this.grant=grant;this.at=at;
        }
    }
    private final Map<String,Event> pending=new LinkedHashMap<>();
    private String ring="";
    private long since;
    void disable(){pending.clear();}
    void clear(){pending.clear();ring="";}
    void ring(String id,long now){ring=id;since=now;}
    void end(String id){if(id.equals(ring))ring="";}
    boolean ringing(String id,long now,boolean active){
        return active&&!id.isEmpty()&&id.equals(ring)&&now>=since&&now-since<90000;
    }
    void offer(String signal,String kind,String id,int grant,long now){
        if(pending.size()>=32)pending.remove(pending.keySet().iterator().next());
        pending.put(signal,new Event(kind,id,grant,now));
    }
    void deleted(String id){pending.values().removeIf(e->e.id.equals(id));}
    Event take(String signal,int access,long now,boolean active){
        Event e=pending.remove(signal);
        if(e==null||now<e.at||now-e.at>MAX_AGE_MS||(e.grant&access)==0)return null;
        if(e.kind.equals("call")&&!ringing(e.id,now,active))return null;
        return e;
    }
}

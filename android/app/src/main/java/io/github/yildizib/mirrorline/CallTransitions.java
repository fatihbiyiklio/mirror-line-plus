package io.github.yildizib.mirrorline;

/** Merges the two native telephony sources without generating two incoming calls. */
public final class CallTransitions {
    public enum Event { RING_START, RING_UPDATE, ANSWERED, MISSED, ENDED, STATE_ONLY, NONE }
    private String previous;
    public Event accept(String state) {
        if (!"RINGING".equals(state) && !"OFFHOOK".equals(state) && !"IDLE".equals(state))
            return Event.NONE;
        String last = previous;
        previous = state;
        if ("RINGING".equals(state))
            return "RINGING".equals(last) ? Event.RING_UPDATE : Event.RING_START;
        if (state.equals(last)) return Event.NONE;
        if ("RINGING".equals(last))
            return "OFFHOOK".equals(state) ? Event.ANSWERED : Event.MISSED;
        if ("OFFHOOK".equals(last) && "IDLE".equals(state)) return Event.ENDED;
        return Event.STATE_ONLY;
    }
}

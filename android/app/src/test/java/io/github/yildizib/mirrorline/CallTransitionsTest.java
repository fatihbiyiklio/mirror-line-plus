package io.github.yildizib.mirrorline;

/** Host-side test, no Android runtime or personal call data required. */
public final class CallTransitionsTest {
    private static void check(CallTransitions tracker, String state, CallTransitions.Event expected) {
        if (tracker.accept(state) != expected)
            throw new AssertionError(state + " expected " + expected);
    }
    public static void main(String[] args) {
        var c = new CallTransitions();
        check(c, "IDLE", CallTransitions.Event.STATE_ONLY);
        check(c, "RINGING", CallTransitions.Event.RING_START); // listener-only first event
        check(c, "RINGING", CallTransitions.Event.RING_UPDATE); // duplicate broadcast
        check(c, "OFFHOOK", CallTransitions.Event.ANSWERED);
        check(c, "OFFHOOK", CallTransitions.Event.NONE);
        check(c, "IDLE", CallTransitions.Event.ENDED);
        check(c, "IDLE", CallTransitions.Event.NONE);
        check(c, "RINGING", CallTransitions.Event.RING_START);
        check(c, "IDLE", CallTransitions.Event.MISSED);
        check(c, "IDLE", CallTransitions.Event.NONE);
        check(c, "OFFHOOK", CallTransitions.Event.STATE_ONLY); // outgoing
        check(c, "IDLE", CallTransitions.Event.ENDED);
        check(c, "invalid", CallTransitions.Event.NONE);
        check(c, "RINGING", CallTransitions.Event.RING_START);
        System.out.println("Call state deduplication and listener-only transitions passed");
    }
}

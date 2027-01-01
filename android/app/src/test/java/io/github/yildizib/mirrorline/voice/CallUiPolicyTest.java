package io.github.yildizib.mirrorline.voice;

/** Host-side regression tests; permission combinations without an Android device. */
public final class CallUiPolicyTest {
    private static void check(boolean condition) { if (!condition) throw new AssertionError(); }
    public static void main(String[] args) {
        check(!CallUiPolicy.handsetSupported(30));
        for (int sdk : new int[]{31, 32}) {
            check(CallUiPolicy.handsetSupported(sdk));
            check(!CallUiPolicy.sourceVoiceSupported(sdk, false, false));
            check(CallUiPolicy.sourceVoiceSupported(sdk, true, false));
            check(CallUiPolicy.sourceVoiceSupported(sdk, false, true));
            check(CallUiPolicy.legacySourceSupported(sdk, true));
            check(!CallUiPolicy.legacySourceSupported(sdk, false)); // OEM must still pass CallService checks
            check(CallUiPolicy.notificationsAllowed(sdk, true, false));
            check(!CallUiPolicy.notificationsAllowed(sdk, false, true));
            check(CallUiPolicy.fullScreenAllowed(sdk, false));
        }
        check(CallUiPolicy.sourceVoiceSupported(33, true, false));
        check(!CallUiPolicy.sourceVoiceSupported(33, false, false));
        check(!CallUiPolicy.sourceVoiceSupported(33, false, true)); // no legacy fallback on newer OS
        check(!CallUiPolicy.legacySourceSupported(30, true));
        check(!CallUiPolicy.notificationsAllowed(33, true, false));
        check(CallUiPolicy.notificationsAllowed(33, true, true));
        check(CallUiPolicy.fullScreenAllowed(33, false));
        check(!CallUiPolicy.fullScreenAllowed(34, false));
        check(CallUiPolicy.fullScreenAllowed(34, true));
        check(CallUiPolicy.routesVerified(true, true, true));
        check(!CallUiPolicy.routesVerified(true, true, false));
        check(!CallUiPolicy.routesVerified(true, false, true));
        check(!CallUiPolicy.routesVerified(true, false, false));
        check(CallUiPolicy.routesVerified(false, false, true));
        System.out.println("Android 12/13/14 call UI, permission and dual-route policy checks passed");
    }
}

package io.github.yildizib.mirrorline.voice;

/** Platform-version checks, kept separate from user-granted system permissions. */
public final class CallUiPolicy {
    private CallUiPolicy() {}
    public static boolean handsetSupported(int sdk) { return sdk >= 31; }
    // Android 12 has a device-dependent legacy shared-call path. It is
    // usable only with the actual system-granted capture permission and
    // verified RX/TX routing, not merely a request to route.
    public static boolean legacySourceSupported(int sdk, boolean systemCapturePermission) {
        return sdk >= 31 && sdk <= 32 && systemCapturePermission;
    }
    public static boolean sourceVoiceSupported(int sdk, boolean modernPermission,
                                               boolean legacyCapturePermission) {
        return handsetSupported(sdk) && (modernPermission
                || legacySourceSupported(sdk, legacyCapturePermission));
    }
    public static boolean routesVerified(boolean legacy, boolean rx, boolean tx) {
        return tx && (!legacy || rx);
    }
    public static boolean notificationsAllowed(int sdk, boolean appEnabled, boolean runtimeGranted) {
        return handsetSupported(sdk) && appEnabled && (sdk < 33 || runtimeGranted);
    }
    public static boolean fullScreenAllowed(int sdk, boolean specialPermission) {
        return handsetSupported(sdk) && (sdk < 34 || specialPermission);
    }
}

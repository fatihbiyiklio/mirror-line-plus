// Flutter 3.50 still generates GlobalMaterialLocalizations for the SDK delegates.
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get historyDeleteError => 'Could not delete these entries. Try again.';

  @override
  String get sharedTitle => 'Start with shared audio';

  @override
  String get sharedHint =>
      'Enable if isolated routing causes loss of audio. This phone’s microphone and earpiece may remain active on subsequent calls. When off, isolated routing is tried first.';

  @override
  String get setupHeader => 'Permissions and setup guide';

  @override
  String get setupCheck => 'Check permissions';

  @override
  String get setupHint =>
      'Tap a missing permission to request it from Android. The list updates each time you return.';

  @override
  String get setupGuide => 'Continue to guide';

  @override
  String get setupFinish => 'Finish';

  @override
  String get setupOptional => 'Other features';

  @override
  String get setupAlerts => 'Call and service notifications';

  @override
  String get setupPhone => 'Phone, call log and answering';

  @override
  String get setupLan => 'Local network and nearby devices';

  @override
  String get setupSms => 'Receive, read and send SMS';

  @override
  String get setupMic => 'Call microphone';

  @override
  String get setupCamera => 'Camera for scanning QR codes';

  @override
  String get setupContacts => 'Contacts for caller names';

  @override
  String get setupListener => 'Access to other apps’ notifications';

  @override
  String get setupBattery => 'Battery exemption for background operation';

  @override
  String get setupAlarms => 'Exact alarms for reconnection';

  @override
  String get setupMiuiConfirm =>
      'I checked the Xiaomi permissions in system settings';

  @override
  String get setupBootManualTitle =>
      'Restart Shizuku after reboot on Android 12';

  @override
  String get setupBootManual =>
      'After rebooting Android 12, you may need to start Shizuku again on your trusted Wi-Fi network. Use wireless debugging only on a network you trust.';

  @override
  String get setupSourceAudioGranted =>
      'The Shizuku service has the system audio permission; actual RX and TX routes will be verified during a call.';

  @override
  String get setupSourceAudioDenied =>
      'The Shizuku service’s system audio permission could not be verified. Audio relay cannot start unless Android grants it; call alerts and other features remain available.';

  @override
  String get setupLegacyAudio =>
      'Android 12: two-way audio requires the device’s legacy telephony audio path and the Shizuku service’s system permission. In this experimental shared mode the SIM phone’s microphone and earpiece may remain active. Audio relay starts only after both routes are verified.';

  @override
  String get setupVoiceUnsupported =>
      'This device does not expose the system API required to transfer SIM call audio. Calls, SMS, and notifications can still be mirrored; two-way call audio cannot be transferred.';

  @override
  String get setupReviewMissing => 'Complete missing permissions';

  @override
  String get setupMiuiTitle => 'Xiaomi / Redmi / POCO call screen permissions';

  @override
  String get setupMiuiHint =>
      'App info → Other permissions: allow Show on Lock screen, Open new windows while running in the background, and Display pop-up windows. In Notifications → Calls, enable lock screen and pop-up notifications. Enable background autostart and set Battery saver to No restrictions. MIUI manages these permissions separately; MirrorLine+ cannot grant them automatically.';

  @override
  String get setupRing => 'Pop-up notifications for calls';

  @override
  String get setupInfo => 'Open app info';

  @override
  String get setupError =>
      'Couldn\'t complete the action. Check permissions in Android settings.';

  @override
  String get setupMissing => 'Missing';

  @override
  String get setupReady => 'Ready';

  @override
  String get setupRefresh => 'Check again';

  @override
  String get setupWireless => 'Set up Shizuku without a computer';

  @override
  String get setupInstalled => 'Shizuku installed';

  @override
  String get setupRunning => 'Shizuku running';

  @override
  String get setupGrant => 'Shizuku permission for MirrorLine+';

  @override
  String get setupInstall => 'Download Shizuku';

  @override
  String get setupOpen => 'Open Shizuku';

  @override
  String get setupAbout => 'About phone';

  @override
  String get setupDev => 'Open developer options';

  @override
  String get setupAuth => 'Request Shizuku access';

  @override
  String get setupWifiTitle => 'Connect to a trusted Wi-Fi network';

  @override
  String get setupWifi =>
      'Install Shizuku on the SIM phone only and allow its notifications. If it is running, skip to authorization.';

  @override
  String get setupDebugTitle => 'Enable wireless debugging';

  @override
  String get setupDebug =>
      'On Samsung, open Settings → About phone → Software information and tap Build number 7 times. Go back to Settings → Developer options and enable Wireless debugging. Enable USB debugging too if Shizuku requests it. No cable is needed.';

  @override
  String get setupCodeTitle => 'Pair Shizuku with this phone';

  @override
  String get setupCode =>
      'In Shizuku select Start via wireless debugging → Pairing. In Android tap the Wireless debugging row, then Pair device with pairing code. Enter the six digits only in the Shizuku notification. This code is separate from phone pairing.';

  @override
  String get setupStartTitle => 'Start the service and authorize';

  @override
  String get setupStart =>
      'Tap Start under wireless debugging in Shizuku. Return here when it is running and authorize MirrorLine+. Pairing is usually retained.';

  @override
  String get setupBoot => 'Shizuku startup setting and system permission';

  @override
  String get setupBootHint =>
      'Check Shizuku is running and authorized after boot. If needed, select Start in Shizuku on the same trusted Wi-Fi. Pair again only if Shizuku is missing in Android’s Wireless debugging → Paired devices.';

  @override
  String get setupBootTitle => 'Reconnect after a reboot';

  @override
  String get setupBootGuide =>
      'Use Shizuku 13.6 or later on Android 13 or later. If prompted, allow debugging every time only on your private Wi-Fi. Start Shizuku once via wireless debugging. In Shizuku → Settings → Startup, check Start on boot. Some versions include “root” in its label. After restarting, unlock and connect to the same Wi-Fi network. MirrorLine+ waits for the service and connects automatically. If the alert remains, tap it and select Start in Shizuku. Automatic startup can re-enable wireless debugging and extend debugging authorizations.';

  @override
  String get setupSourcePair =>
      'On the same Wi-Fi network, choose Show QR here and Scan QR on the second phone. Confirm pairing. In Settings → Sounds and phone controls, enable answering with audio. Before leaving home, check that Shizuku is running. Turn on Mobile Hotspot here and connect the other phone to it. No new QR code is needed.';

  @override
  String get setupHandsetPair =>
      'Only the SIM phone needs Shizuku. On the same Wi-Fi network, scan the SIM phone’s QR once, confirm pairing and enable answering with audio on the SIM phone. When away from home, connect this phone to the SIM phone’s Mobile Hotspot. You can enable auto reconnect for that network.';

  @override
  String get setupPaired =>
      'These phones are already paired. No new QR is needed.';

  @override
  String get setupControls =>
      'Tap Answer or Decline on the lock screen. When unlocked Android may show a banner. Once connected you can mute, switch to speaker or end the call.';

  @override
  String get setupControlsTitle => 'Answer from the lock screen';

  @override
  String get setupLast => 'Enable call audio transfer';

  @override
  String get setupExisting =>
      'In Settings → Sounds and phone controls, check answering with audio is enabled for the paired device. Transfer starts only for SIM calls answered on that device.';

  @override
  String get setupBack => 'Back to permissions';

  @override
  String get setupLater => 'Later';

  @override
  String get setupRemaining =>
      'Some permissions are missing. Related features may be unavailable until you grant them.';

  @override
  String get liveTitle => 'Sounds and phone controls';

  @override
  String get liveCallSound => 'Call ringtone';

  @override
  String get liveSmsSound => 'SMS sound';

  @override
  String get liveAppSound => 'App notification sound';

  @override
  String get liveSoundHint =>
      'Tap Sound in Android settings. These settings affect only MirrorLine+ notifications on this phone.';

  @override
  String get liveAllowAnswer => 'Answer and talk on the paired phone';

  @override
  String get voicePrepare => 'Set up microphone and notifications';

  @override
  String get voiceReady =>
      'Permissions are ready for answering from the lock screen.';

  @override
  String get liveAllowReply => 'Allow the paired phone to reply';

  @override
  String get liveReplyInfo =>
      'Only active notifications that offer direct reply in watched apps.';

  @override
  String get liveAudioInfo =>
      'Use the earpiece and microphone on this phone. Use the call screen to mute or switch to speaker.';

  @override
  String get liveSourceInfo =>
      'If isolated routing fails, shared two-way audio starts. This phone’s earpiece and microphone may remain active. Muting the other phone does not mute this one. Calls may continue here if transfer stops.';

  @override
  String get voiceFullScreen => 'Full-screen call permission';

  @override
  String get voiceFullScreenHint =>
      'Allow MirrorLine+ in Android settings to see incoming calls full screen when locked.';

  @override
  String get liveAnswer => 'Answer and talk';

  @override
  String get liveReply => 'Reply';

  @override
  String get liveSend => 'Send';

  @override
  String get liveSubmitted => 'Reply handed to the source app.';

  @override
  String get liveAnswerSent => 'Connecting secure call audio…';

  @override
  String get liveFailed =>
      'Action unavailable. Check permissions and whether the call or notification is still active on the source.';

  @override
  String get liveDisabled =>
      'Enable this action in Settings → Sounds and phone controls on the SIM phone.';

  @override
  String get liveOffline =>
      'Phones are disconnected. The action was not queued.';

  @override
  String get liveUnknown =>
      'No confirmation. Check the source phone before trying again.';

  @override
  String get liveWa => 'WhatsApp calls';

  @override
  String get liveWaGuide =>
      'Open WhatsApp on the phone without a SIM. During setup select ⋮ → Link as companion device. On the phone with your account, go to Linked devices → Link a device and scan the WhatsApp QR. Answer calls directly in WhatsApp on the linked phone.';

  @override
  String get liveSettingsError =>
      'Could not open settings. Check Android app settings.';

  @override
  String get liveOkay => 'OK';

  @override
  String get appTitle => 'MirrorLine+';

  @override
  String get splashTagline => 'Two phones, end-to-end encrypted connection';

  @override
  String get navHome => 'Home';

  @override
  String get navCalls => 'Calls';

  @override
  String get navSms => 'SMS';

  @override
  String get navNotifications => 'Notifications';

  @override
  String get navSettings => 'Settings';

  @override
  String get homeFeedEmpty => 'No activity yet';

  @override
  String get roleTitle => 'Role Selection';

  @override
  String get rolePrompt => 'Which role should this phone take?';

  @override
  String get roleHint => 'You can change the role later in settings.';

  @override
  String get roleMain => 'Main Phone';

  @override
  String get roleMainDesc =>
      'Answer calls and talk on this phone without a SIM, and reply to texts and notifications.';

  @override
  String get roleSource => 'Other Phone';

  @override
  String get roleSourceDesc =>
      'The device with the SIM that captures call and SMS events in the background.';

  @override
  String get roleMainSelected => 'Main Phone selected';

  @override
  String get roleSourceSelected => 'Other Phone selected';

  @override
  String get batteryDialogTitle => 'Reliable background operation';

  @override
  String get batteryDialogBody =>
      'Since this device is the \"Other Phone\", it must keep running continuously, even with the screen off, to capture call/SMS events. You need to exempt this app from Android\'s battery optimization.\n\nNote: this means slightly higher battery consumption -- a conscious trade-off for keeping the connection alive. You can also enable this later in Settings.';

  @override
  String get later => 'Later';

  @override
  String get setupNow => 'Set Up Now';

  @override
  String get pairingTitle => 'Pair Device';

  @override
  String get pairingShowQr => 'Show QR';

  @override
  String get pairingScanQr => 'Scan QR';

  @override
  String get pairingSelectRoleFirst => 'You must select a role first.';

  @override
  String get pairingSelectRoleButton => 'Select Role';

  @override
  String get pairingOtherScanHint => 'Have the other phone scan this QR code.';

  @override
  String get pairingRequestReceived => 'Pairing request received!';

  @override
  String get verificationCodeLabel => 'VERIFICATION CODE';

  @override
  String get pairingCodeMatch => 'The code must be the same on both devices.';

  @override
  String pairingWaiting(String device) {
    return 'Waiting to pair with $device...';
  }

  @override
  String get pairingCancel => 'Cancel';

  @override
  String get pairingRetry => 'Retry';

  @override
  String get pairingScanPrompt => 'Scan the other device\'s QR code';

  @override
  String get pairingStartScan => 'Start Scanning';

  @override
  String get pairingRequestTitle => 'Pairing Request';

  @override
  String pairingRequestFrom(String device) {
    return '$device wants to pair with you.';
  }

  @override
  String get pairingReject => 'Reject';

  @override
  String get pairingConfirm => 'Confirm';

  @override
  String get pairingConfirmTitle => 'Confirm Pairing';

  @override
  String pairingConfirmBody(String device) {
    return 'You will pair with $device.';
  }

  @override
  String pairingPairedWith(String device) {
    return 'Paired with $device!';
  }

  @override
  String get pairingInvalidQr => 'Invalid QR code format';

  @override
  String get pairingUnknownDevice => 'Unknown Device';

  @override
  String get pairingErrorConnectionFailed =>
      'Could not reach the other phone. Keep its QR screen open, connect both phones to the same Wi-Fi, check VPN and guest network settings, then scan the current code again.';

  @override
  String get pairingLanPermission =>
      'Both phones need local network access. Allow Nearby devices for MirrorLine+, then try again.';

  @override
  String get pairingLanUnavailable =>
      'No local address is available. Connect to Wi-Fi and try again.';

  @override
  String get pairingListenerUnavailable =>
      'This phone is not listening for pairing requests. Retry or scan the code on the other phone.';

  @override
  String get pairingErrorRejectedOrTimedOut =>
      'Pairing was rejected or timed out.';

  @override
  String get pairingErrorHandshake => 'Pairing error';

  @override
  String get pairingErrorRejected => 'Pairing rejected.';

  @override
  String get pairingErrorAckTimeout =>
      'Pairing could not complete (no confirmation from the other device). Try again.';

  @override
  String get settingsThisDevice => 'This Device';

  @override
  String get settingsNoDeviceInfo => 'No device info yet. Select a role.';

  @override
  String get settingsPairedDevice => 'Paired Device';

  @override
  String get settingsNotPairedHint =>
      'Not paired yet. Scan on the other device:';

  @override
  String get settingsConnectionDiag => 'Connection Diagnostics';

  @override
  String get settingsLocalIp => 'This device IP';

  @override
  String get settingsPeerIp => 'Peer device IP';

  @override
  String get settingsServer => 'Server';

  @override
  String settingsServerRunning(int port) {
    return 'running (port $port)';
  }

  @override
  String get settingsServerStopped => 'stopped';

  @override
  String get settingsLastBeacon => 'Last beacon';

  @override
  String get settingsNoBeacon => 'none yet';

  @override
  String get settingsConnectAttempts => 'Attempt count';

  @override
  String get settingsPairedDevices => 'Paired Devices';

  @override
  String get settingsNoPairedDevices => 'No paired devices yet.';

  @override
  String get settingsPort => 'Port';

  @override
  String get settingsIpLabel => 'IP';

  @override
  String get settingsPublicKeyLabel => 'Public Key';

  @override
  String get settingsRoleLabel => 'Role';

  @override
  String get settingsCounterpartSuffix => ' (peer)';

  @override
  String get settingsIpUnknown => 'unknown';

  @override
  String get settingsForceReconnect => 'Force Reconnect';

  @override
  String get settingsForceConnectTitle => 'Connecting...';

  @override
  String get settingsForceConnectNoPeer => 'No paired device';

  @override
  String get settingsForceConnectDone => 'Connected';

  @override
  String get settingsForceConnectFailed => 'Could not connect';

  @override
  String get settingsForceConnectClose => 'Close';

  @override
  String get settingsPairDevice => 'Pair Device';

  @override
  String get settingsChangeRole => 'Change Role';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsRemoveBatteryOpt => 'Remove battery optimization';

  @override
  String get settingsRemoveBatteryOptDesc =>
      'For the app to run reliably in the background';

  @override
  String get settingsBatteryOpened => 'Battery settings opened';

  @override
  String get settingsNotifAccess => 'Notification access';

  @override
  String get settingsNotifAccessDesc =>
      'Required to mirror notifications from the other phone';

  @override
  String get settingsWatchedApps => 'Watched apps';

  @override
  String get settingsWatchedAppsDesc =>
      'Choose which apps\' notifications get mirrored';

  @override
  String get watchedAppsTitle => 'Watched apps';

  @override
  String get watchedAppsSearchHint => 'Search apps...';

  @override
  String get settingsRunTests => 'Run tests';

  @override
  String get settingsRunTestsDesc =>
      'Send a fake call, SMS and notification to the paired device';

  @override
  String get runTestsTitle => 'Run tests';

  @override
  String get runTestsButton => 'Run tests';

  @override
  String get runTestsEmpty => 'No tests run yet';

  @override
  String get runTestsSent => 'Sent';

  @override
  String get runTestsQueued => 'Queued';

  @override
  String get runTestsCallType => 'Test call';

  @override
  String get runTestsSmsType => 'Test SMS';

  @override
  String get runTestsNotificationType => 'Test notification';

  @override
  String get runTestsNotConnected =>
      'You must be connected to a paired device to run tests';

  @override
  String get settingsKeepPermissions => 'Don\'t remove permissions when unused';

  @override
  String get settingsKeepPermissionsDesc =>
      'Turn off \"Remove permissions if unused\" (\"App not in use\" on HyperOS) in App Info -- if left on, Android may revoke SMS/call permissions after a few months';

  @override
  String get settingsAutoStart => 'Background autostart permission';

  @override
  String get settingsAutoStartKnown =>
      'This device\'s manufacturer (Xiaomi/Huawei/OPPO/Vivo/Samsung etc.) may apply extra background restrictions -- add this app to the allowlist here';

  @override
  String get settingsAutoStartFallback =>
      'If manufacturer settings aren\'t found, App Info opens';

  @override
  String get settingsBatterySaver => 'Battery saver exception';

  @override
  String get settingsBatterySaverDesc =>
      'This device\'s manufacturer (HyperOS/MIUI) uses a separate battery saver list -- select \"No restrictions\" here too so the connection doesn\'t drop with the screen off';

  @override
  String get settingsResetDevice => 'Reset Device';

  @override
  String get settingsResetDesc => 'Delete all data and generate new QR';

  @override
  String get settingsResetConfirmTitle => 'Reset Device';

  @override
  String get settingsResetConfirmBody =>
      'All pairing info, call and SMS history will be deleted. A new QR will be generated.';

  @override
  String get settingsResetDone => 'Device reset';

  @override
  String get settingsDangerZone => 'Danger Zone';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System language';

  @override
  String get connStatusConnected => 'Connected';

  @override
  String get connStatusDisconnected => 'Disconnected';

  @override
  String get connStatusConnecting => 'Connecting...';

  @override
  String get connBannerOffline =>
      'Searching for the paired phone. Use the same Wi-Fi network or the SIM phone’s Mobile Hotspot.';

  @override
  String get connErrorServerStartFailed => 'Could not start server';

  @override
  String get connErrorPeerIpUnknown =>
      'Peer device IP unknown (waiting for beacon)';

  @override
  String get connErrorConnectFailed =>
      'Connection failed (server down or unreachable)';

  @override
  String get callStatusRinging => 'Ringing';

  @override
  String get callStatusAnswered => 'Answered';

  @override
  String get callStatusMissed => 'Missed';

  @override
  String get callStatusRejected => 'Rejected';

  @override
  String get callStatusEnded => 'Ended';

  @override
  String get callStatusFailed => 'Failed';

  @override
  String get callUnknownNumber => 'Unknown number';

  @override
  String get callsEmpty => 'No incoming calls yet';

  @override
  String callsSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get callsDeleteSelected => 'Delete selected calls';

  @override
  String callsDeleteConfirmBody(int groups, int count) {
    return '$count calls from $groups contacts will be permanently deleted.';
  }

  @override
  String get callsDeleted => 'Selected calls deleted';

  @override
  String callsCallCount(int count) {
    return '$count calls';
  }

  @override
  String get callsRejected => 'Call rejected';

  @override
  String get callsSelectMode => 'Select calls';

  @override
  String callsDeleteOne(int count) {
    return '$count call(s) will be permanently deleted.';
  }

  @override
  String get smsStatusReceived => 'Received';

  @override
  String get smsStatusSent => 'Sent';

  @override
  String get smsStatusDelivered => 'Delivered';

  @override
  String get smsStatusSending => 'Sending';

  @override
  String get smsStatusFailed => 'Failed';

  @override
  String get smsUnknownSender => 'Unknown sender';

  @override
  String get smsEmpty => 'No messages yet';

  @override
  String smsSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get smsDeleteSelected => 'Delete selected conversations';

  @override
  String smsDeleteConfirmBody(int count) {
    return '$count conversation(s) and all their messages will be permanently deleted.';
  }

  @override
  String get smsDeleted => 'Selected conversations deleted';

  @override
  String get smsSelectMode => 'Select messages';

  @override
  String get smsReplyHint => 'Type your reply...';

  @override
  String get runTestsCallLabel => 'MirrorLine+ Test Call';

  @override
  String get runTestsSmsBody =>
      'This is a test SMS from MirrorLine+ diagnostics.';

  @override
  String get runTestsNotificationApp => 'MirrorLine+ Test';

  @override
  String get runTestsNotificationTitle => 'Test Notification';

  @override
  String get runTestsNotificationBody =>
      'This is a test notification from MirrorLine+ diagnostics.';

  @override
  String get notificationsEmpty => 'No notifications yet';

  @override
  String notificationsSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get notificationsClearAll => 'Clear all';

  @override
  String historyClearCalls(int count) {
    return '$count call records will be removed. Active calls are kept.';
  }

  @override
  String historyClearSms(int count) {
    return '$count messages will be removed. Pending messages are kept.';
  }

  @override
  String get historySourceScope =>
      'Matching MirrorLine+ records on connected devices will also be removed. The original phone records are kept.';

  @override
  String get historyLocalScope =>
      'Only MirrorLine+ history on this device will be removed.';

  @override
  String get notificationsSourceScope =>
      'These entries will also be removed from MirrorLine+ on connected devices.';

  @override
  String get notificationsLocalScope =>
      'Only entries in MirrorLine+ on this device will be deleted.';

  @override
  String get notificationsDeleteSelected => 'Delete selected notifications';

  @override
  String notificationsDeleteConfirmBody(int count) {
    return '$count notification(s) will be permanently deleted.';
  }

  @override
  String get notificationsDeleted => 'Selected notifications deleted';

  @override
  String notificationsEventCount(int count) {
    return '$count notifications';
  }

  @override
  String get notificationsSelectMode => 'Select notifications';

  @override
  String notificationsDeleteOne(int count) {
    return '$count notification(s) will be permanently deleted.';
  }

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonCancel => 'Cancel';

  @override
  String commonError(String error) {
    return 'Error: $error';
  }

  @override
  String get commonSelect => 'Select';

  @override
  String get commonDeleteSelected => 'Delete selected';

  @override
  String get commonToday => 'Today';

  @override
  String get commonYesterday => 'Yesterday';
}

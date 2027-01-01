import 'package:mirrorline/core/services/permission_service.dart';
import 'package:mirrorline/core/telephony/telephony_channel.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SetupController {
  final String role;
  const SetupController(this.role) : assert(role == 'main' || role == 'source');
  bool get source => role == 'source';
  String get _key => 'setup.v8.$role';
  String get _miuiKey => 'setup.miuiConfirmed.$role';

  // The stored marker only records a completed guide. Permissions can be
  // revoked later, so re-audit the actual OS state every foreground opening.
  Future<bool> shouldShow() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_key) != true) return true;
    try {
      return needsAttention(await audit());
    } catch (_) {
      return true;
    }
  }

  Future<bool> finish(Map<String, bool> status) async {
    if (needsAttention(status)) return false;
    return (await SharedPreferences.getInstance()).setBool(_key, true);
  }

  Future<void> confirmMiui(bool checked) async {
    await (await SharedPreferences.getInstance()).setBool(_miuiKey, checked);
  }

  List<String> get requiredChecks => [
    'alerts',
    'lan',
    if (source) ...[
      'phone',
      'sms',
      'contacts',
      'listener',
    ] else ...[
      'mic',
      'full',
      'ring',
      'camera',
    ],
    'battery',
    'alarms',
  ];
  List<String> get shizuku =>
      source ? const ['installed', 'running', 'grant'] : const [];

  bool needsAttention(Map<String, bool> status) {
    if (status.isEmpty || status['alerts'] != true) return true;
    final always = [
      'alerts',
      'battery',
      if (source) ...[
        'phone',
        'sms',
        'contacts',
        'listener',
      ] else ...[
        'mic',
        'ring',
        'camera',
      ],
    ];
    if (always.any((k) => status[k] != true)) return true;
    if (source &&
        status['voicePlatform'] != false &&
        shizuku.any((k) => status[k] != true)) {
      return true;
    }
    return requiredChecks.any(
          (k) => status.containsKey(k) && status[k] != true,
        ) ||
        (status['miui'] == true && status['miuiConfirmed'] != true);
  }

  Future<Map<String, bool>> audit() async {
    final native = await TelephonyChannel.setupStatus(role);
    if (native.isEmpty) throw StateError('Android');
    final values = Map<String, bool>.of(native);
    if (source) {
      values['listener'] =
          await TelephonyChannel.isNotificationListenerEnabled();
    }
    if (values['miui'] == true) {
      final prefs = await SharedPreferences.getInstance();
      values['miuiConfirmed'] = prefs.getBool(_miuiKey) == true;
    }
    return values;
  }

  Future<bool> open(String page) =>
      TelephonyChannel.invokeAction('setupOpen', {'page': page});

  Future<bool> act(String key) async {
    if (key == 'info') return PermissionService.openAppInfoSettings();
    if (!requiredChecks.contains(key) && !shizuku.contains(key)) {
      return false;
    }
    switch (key) {
      case 'listener':
        await TelephonyChannel.openNotificationListenerSettings();
        return true;
      case 'full':
        return TelephonyChannel.invokeAction('voiceFullScreen');
      case 'ring':
      case 'alarms':
        return open(key);
      case 'battery':
        return PermissionService.requestIgnoreBatteryOptimizations();
      case 'installed':
      case 'running':
        return open('shizuku');
      case 'grant':
        return TelephonyChannel.invokeAction('voiceAuthorize');
      case 'lan':
        if (await PermissionService.localNetworkAccess(request: true)) {
          return true;
        }
        return PermissionService.openAppInfoSettings();
      default:
        final permission = switch (key) {
          'phone' => Permission.phone,
          'sms' => Permission.sms,
          'alerts' => Permission.notification,
          'camera' => Permission.camera,
          'mic' => Permission.microphone,
          'contacts' => Permission.contacts,
          _ => null,
        };
        if (permission == null) return false;
        if (await permission.isGranted ||
            await permission.isPermanentlyDenied) {
          return PermissionService.openAppInfoSettings();
        }
        final result = await permission.request();
        if (result.isPermanentlyDenied) {
          return PermissionService.openAppInfoSettings();
        }
        return result.isGranted;
    }
  }

  Future<void> startIfReady(Map<String, bool> status) async {
    if (source &&
        status['phone'] == true &&
        status['sms'] == true &&
        status['alerts'] == true) {
      await TelephonyChannel.startListening();
    }
  }
}

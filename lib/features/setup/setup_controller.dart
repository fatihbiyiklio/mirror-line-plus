import 'package:mirrorline/core/services/permission_service.dart';
import 'package:mirrorline/core/telephony/telephony_channel.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SetupController {
  final String role;
  const SetupController(this.role) : assert(role == 'main' || role == 'source');
  bool get source => role == 'source';
  String get _key => 'setup.v6.$role';
  Future<bool> shouldShow() async =>
      (await SharedPreferences.getInstance()).getBool(_key) != true;
  Future<void> finish() async {
    await (await SharedPreferences.getInstance()).setBool(_key, true);
  }

  List<String> get requiredChecks => [
    'alerts',
    'lan',
    if (source) ...['phone', 'sms'] else ...['mic', 'full', 'ring'],
  ];
  List<String> get otherChecks => [
    if (source) ...['contacts', 'listener'] else 'camera',
    'battery',
    'alarms',
  ];
  List<String> get shizuku =>
      source ? const ['installed', 'running', 'grant'] : const [];

  Future<Map<String, bool>> audit() async {
    final values = await TelephonyChannel.setupStatus(role);
    if (values.isEmpty) throw StateError('Android');
    if (source) {
      values['listener'] =
          await TelephonyChannel.isNotificationListenerEnabled();
    }
    return values;
  }

  Future<bool> open(String page) =>
      TelephonyChannel.invokeAction('setupOpen', {'page': page});

  Future<bool> act(String key) async {
    if (key == 'info') return PermissionService.openAppInfoSettings();
    if (!requiredChecks.contains(key) &&
        !otherChecks.contains(key) &&
        !shizuku.contains(key)) {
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

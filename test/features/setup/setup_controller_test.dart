import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/features/setup/setup_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('io.github.yildizib.mirrorline/telephony');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  const sim = SetupController('source');
  const handset = SetupController('main');
  test('handset never asks for Shizuku or cellular permissions', () async {
    expect(handset.shizuku, isEmpty);
    expect(
      handset.requiredChecks,
      containsAll(['mic', 'alerts', 'full', 'lan', 'ring']),
    );
    for (final key in ['phone', 'sms', 'grant', 'contacts', 'listener']) {
      expect(await handset.act(key), isFalse);
    }
  });
  test(
    'SIM phone checks Shizuku separately and does not request a microphone',
    () async {
      expect(sim.shizuku, ['installed', 'running', 'grant']);
      expect(
        sim.requiredChecks,
        containsAll(['phone', 'sms', 'lan', 'alerts', 'listener', 'contacts']),
      );
      expect(await sim.act('mic'), isFalse);
      expect(await sim.act('full'), isFalse);
    },
  );
  test('finishing setup is local to the selected role', () async {
    SharedPreferences.setMockInitialValues({});
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'setupStatus') {
        return {
          'alerts': true,
          'mic': true,
          'ring': true,
          'camera': true,
          'battery': true,
        };
      }
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await handset.shouldShow(), isTrue);
    expect(await handset.finish(await handset.audit()), isTrue);
    expect(await handset.shouldShow(), isFalse);
    expect(await sim.shouldShow(), isTrue);
  });

  for (final role in ['main', 'source']) {
    test('$role audits permissions on opening even after completion', () async {
      final source = role == 'source';
      final status = <String, bool>{
        'alerts': true,
        'battery': true,
        'alarms': true,
        'miui': true,
        if (source) ...{
          'phone': true,
          'sms': true,
          'contacts': true,
          'voicePlatform': true,
          'installed': true,
          'running': true,
          'grant': true,
        } else ...{
          'mic': true,
          'ring': true,
          'camera': true,
        },
      };
      var listener = true;
      SharedPreferences.setMockInitialValues({});
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'setupStatus') return status;
        if (call.method == 'isNotificationListenerEnabled') return listener;
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final controller = SetupController(role);
      expect(await controller.shouldShow(), isTrue);
      expect(await controller.finish(await controller.audit()), isFalse);
      await controller.confirmMiui(true);
      expect(await controller.finish(await controller.audit()), isTrue);
      expect(await controller.shouldShow(), isFalse);
      if (source) {
        listener = false;
      } else {
        status['ring'] = false;
      }
      expect(await controller.shouldShow(), isTrue);
      expect(await controller.finish(await controller.audit()), isFalse);
    });
  }

  test(
    'unsupported Android 12 source voice does not block normal call setup',
    () async {
      SharedPreferences.setMockInitialValues({});
      const controller = SetupController('source');
      final status = {
        'alerts': true,
        'phone': true,
        'sms': true,
        'contacts': true,
        'listener': true,
        'battery': true,
        'alarms': true,
        'voicePlatform': false,
      };
      expect(controller.needsAttention(status), isFalse);
      expect(controller.needsAttention({...status, 'phone': false}), isTrue);
      expect(
        controller.needsAttention({...status, 'voicePlatform': true}),
        isTrue,
      );
    },
  );
}

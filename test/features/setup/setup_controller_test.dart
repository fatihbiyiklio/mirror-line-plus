import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/features/setup/setup_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
        containsAll(['phone', 'sms', 'lan', 'alerts']),
      );
      expect(sim.otherChecks, containsAll(['listener', 'contacts']));
      expect(await sim.act('mic'), isFalse);
      expect(await sim.act('full'), isFalse);
    },
  );
  test('finishing setup is local to the selected role', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await handset.shouldShow(), isTrue);
    await handset.finish();
    expect(await handset.shouldShow(), isFalse);
    expect(await sim.shouldShow(), isTrue);
  });
}

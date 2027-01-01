import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/features/connection/device_coordinator.dart';

void main() {
  test(
    'only the first handset or computer can claim the same SIM call',
    () async {
      final gate = CallClaims()..ring('call');
      final answer = Completer<bool>();
      final first = gate.take('call', () => answer.future);
      gate.ring('call');
      expect(await gate.take('call', () async => fail('duplicate')), isFalse);
      answer.complete(true);
      expect(await first, isTrue);
      expect(await gate.take('call', () async => true), isFalse);
      gate.finish('call');
      expect(await gate.take('call', () async => true), isFalse);
    },
  );
  test('failed audio setup releases the call for the other device', () async {
    final gate = CallClaims()..ring('a');
    expect(await gate.take('a', () async => false), isFalse);
    expect(await gate.take('a', () async => true), isTrue);
    gate.failedSetup('a');
    expect(await gate.take('a', () async => true), isTrue);
  });
  test('late completion cannot release a different call', () async {
    final gate = CallClaims()..ring('old');
    final answer = Completer<bool>();
    final first = gate.take('old', () => answer.future);
    gate.ring('new');
    expect(await gate.take('new', () async => true), isTrue);
    answer.complete(false);
    await first;
    gate.finish('old');
    expect(await gate.take('new', () async => true), isFalse);
    expect(await gate.take('old', () async => true), isFalse);
  });
  test('PC command ids are deduplicated and SMS input is bounded', () {
    final hub = DeviceCoordinator();
    const id = '5d973cec-0723-469e-9ed6-651c917fdc85';
    expect(hub.newRequest(id), isTrue);
    expect(hub.newRequest(id), isFalse);
    expect(hub.newRequest(''), isFalse);
    expect(DeviceCoordinator.validSms('+905550000000', 'Merhaba'), isTrue);
    expect(DeviceCoordinator.validSms('+905550000000', '  '), isFalse);
    expect(DeviceCoordinator.validSms('*123#', 'x'), isFalse);
    expect(DeviceCoordinator.validSms('123', 'x' * 1601), isFalse);
  });
}

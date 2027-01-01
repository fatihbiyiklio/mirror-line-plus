// ignore: deprecated_member_use
import 'package:mirrorline/shared/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/features/settings/desktop_pairing.dart';

void main() {
  testWidgets(
    'Notification access changes without discarding the existing pairing',
    (tester) async {
      const channel = MethodChannel('io.github.yildizib.mirrorline/telephony');
      final messenger = tester.binding.defaultBinaryMessenger;
      var access = 3;
      final commands = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        commands.add(call.method);
        if (call.method == 'deskStatus') {
          return <String, dynamic>{
            'paired': true,
            'active': true,
            'online': true,
            'access': access,
          };
        }
        if (call.method == 'deskAccess') {
          access = int.parse((call.arguments as Map)['access'] as String);
        }
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(const MaterialApp(home: DesktopPairing()));
      await tester.pump();
      final option = find.text('Bildirimleri gör ve yanıtla');
      await tester.ensureVisible(option);
      await tester.tap(option);
      await tester.pump();
      expect(access, 7);
      await tester.tap(option);
      await tester.pump();
      expect(access, 3);
      expect(commands, isNot(contains('deskForget')));
      expect(commands, isNot(contains('deskPair')));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'Rotating code fits a narrow phone, updates and disappears after pairing',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 740);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const channel = MethodChannel('io.github.yildizib.mirrorline/telephony');
      final binding = tester.binding.defaultBinaryMessenger;
      final events = <String>[];
      var code = 'AX5S2XS7';
      binding.setMockMethodCallHandler(channel, (call) async {
        events.add(call.method);
        if (call.method == 'deskStatus') {
          return <String, dynamic>{
            'access': 7,
            'active': true,
            'online': code.isEmpty,
            'paired': code.isEmpty,
            if (code.isNotEmpty) ...{
              'code': code,
              'generating': true,
              'left': 55,
            },
          };
        }
        return true;
      });
      addTearDown(() => binding.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(const MaterialApp(home: DesktopPairing()));
      await tester.pump();
      expect(find.text('AX5S-2XS7'), findsOneWidget);
      expect(tester.takeException(), isNull);
      code = 'K4TGSY99';
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('K4TG-SY99'), findsOneWidget);
      code = '';
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('K4TG-SY99'), findsNothing);
      expect(find.text('Bilgisayar bağlı'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(events, contains('deskCancel'));
      expect(events, isNot(contains('deskForget')));
      expect(tester.takeException(), isNull);
    },
  );
}

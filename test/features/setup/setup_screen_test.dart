// Same SDK import as the app.
// ignore: deprecated_member_use
import 'package:mirrorline/shared/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/core/data/daos/peer_dao.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/core/data/models/peer.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/setup/setup_screen.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

class _Dao extends PeerDao {
  @override
  Future<Peer?> getPeer() async => null;
}

void main() {
  for (final role in ['main', 'source']) {
    testWidgets('Turkish permission check before guide on $role', (
      tester,
    ) async {
      final sim = role == 'source';
      const channel = MethodChannel('io.github.yildizib.mirrorline/telephony');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <String>[];
      var full = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'setupStatus') {
          expect(call.arguments['role'], role);
          return <String, bool>{
            'alerts': true,
            'battery': false,
            'alarms': false,
            if (sim) ...{
              'phone': false,
              'sms': false,
              'contacts': false,
              'installed': true,
              'boot': true,
              'running': false,
              'grant': false,
            } else ...{
              'full': full,
              'mic': true,
              'camera': true,
            },
          };
        }
        if (call.method == 'isNotificationListenerEnabled') return false;
        if (call.method == 'voiceFullScreen') full = true;
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            peerFacadeProvider.overrideWith((ref) => PeerFacade(dao: _Dao())),
          ],
          child: MaterialApp(
            theme: buildMirrorLineTheme(
              sim ? Brightness.dark : Brightness.light,
            ),
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SetupScreen(role: role),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('İzinleri kontrol et'), findsOneWidget);
      expect(find.text('Geliştirici seçeneklerini aç'), findsNothing);
      expect(calls, ['setupStatus', if (sim) 'isNotificationListenerEnabled']);
      final bootCheck = find.text('Shizuku açılış ayarı ve sistem izni');
      if (sim) {
        await tester.scrollUntilVisible(
          bootCheck,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
      }
      expect(bootCheck, sim ? findsOneWidget : findsNothing);
      if (!sim) {
        expect(find.textContaining('Shizuku'), findsNothing);
        await tester.tap(find.text('Tam ekran arama izni'));
        await tester.pumpAndSettle();
        expect(full, isTrue);
        expect(
          find.textContaining('Kilit ekranında gelen aramaları'),
          findsNothing,
        );
      }
      await tester.tap(find.text('Rehbere devam et'));
      await tester.pumpAndSettle();
      if (sim) {
        expect(find.text('Shizuku’yu aç'), findsWidgets);
        await tester.ensureVisible(find.text('Shizuku’yu aç').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Shizuku’yu aç').first);
        await tester.pumpAndSettle();
        expect(calls, contains('setupOpen'));
        await tester.scrollUntilVisible(
          find.text('Yeniden başlatınca otomatik bağlan'),
          360,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(calls, isNot(contains('voiceAuthorize')));
        expect(find.textContaining('Shizuku 13.6'), findsOneWidget);
      } else {
        expect(find.textContaining('Mobil Erişim Noktası'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Kilit ekranından yanıtla'),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Kilit ekranından yanıtla'), findsOneWidget);
        expect(find.text('Shizuku’yu aç'), findsNothing);
      }
      await tester.tap(find.text('İzinlere dön'));
      await tester.pumpAndSettle();
      expect(find.text('İzinleri kontrol et'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

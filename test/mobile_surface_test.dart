import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/core/data/models/sms_message.dart';
import 'package:mirrorline/features/iphone/iphone_app.dart';
import 'package:mirrorline/features/sms/widgets/sms_thread_tile.dart';
import 'package:mirrorline/features/sms/sms_thread_provider.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/shared/mobile_surface.dart';
import 'package:mirrorline/shared/widgets/selectable_list_scaffold.dart';
import 'iphone_test.dart' show DemoPhone;

Widget shell(Widget screen, Brightness brightness) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildMirrorLineTheme(brightness),
  locale: const Locale('tr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: screen,
);

void narrow(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 610);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
    'Notification details retain the original message and reply target',
    (tester) async {
      narrow(tester);
      final phone = DemoPhone()..open();
      phone.feed.update({
        'type': 'notification_mirrored',
        'data': <String, dynamic>{
          'id': 'demo-note',
          'title': 'Zeynep',
          'appName': 'Sohbet',
          'packageName': 'test.chat',
          'text': 'Bugün buluşalım mı?',
          'replyToken': 'mock-token',
        },
      });
      await tester.pumpWidget(
        shell(IphoneHome(client: phone), Brightness.light),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bildirimler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zeynep'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bugün buluşalım mı?'), findsWidgets);
      expect(
        tester.widget<MobileCompose>(find.byType(MobileCompose)).tooltip,
        'Yanıtla',
      );
      await tester.enterText(find.byType(TextField), 'Olur');
      await tester.pump();
      expect(
        tester.widget<MobileCompose>(find.byType(MobileCompose)).onSend,
        isNotNull,
      );
      expect(phone.feed.replies['3/demo-note']?['target'], 'mock-token');
      Navigator.of(tester.element(find.byType(MobileCompose))).pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 650));
      expect(tester.takeException(), isNull);
    },
  );
  for (final mode in Brightness.values) {
    testWidgets('iPhone $mode reply sheet, active call and large text', (
      tester,
    ) async {
      narrow(tester);
      final demo = DemoPhone()..open();
      await tester.pumpWidget(shell(IphoneHome(client: demo), mode));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SMS'));
      await tester.pumpAndSettle();
      expect(find.byType(PersonBadge), findsOneWidget);
      await tester.tap(find.text('Ece 🦋'));
      await tester.pumpAndSettle();
      expect(find.byType(MessageBalloon), findsOneWidget);
      expect(find.byType(MobileCompose), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Deneme');
      await tester.pump();
      expect(
        tester.widget<MobileCompose>(find.byType(MobileCompose)).onSend,
        isNotNull,
      );
      Navigator.of(tester.element(find.byType(MessageBalloon))).pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 650));
      demo.callId = '1';
      demo.live = true;
      demo.shared = true;
      demo.ring();
      await tester.pump();
      expect(find.text('00:00'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('00:02'), findsOneWidget);
      expect(find.textContaining('açık kalabilir'), findsOneWidget);
      expect(find.text('Aramayı bitir'), findsOneWidget);
      demo.muted = true;
      demo.speaker = true;
      demo.ring();
      await tester.pumpWidget(
        shell(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 610),
              textScaler: TextScaler.linear(1.5),
            ),
            child: IphoneHome(client: demo),
          ),
          mode,
        ),
      );
      await tester.pump();
      expect(find.text('Mikrofonu aç'), findsOneWidget);
      expect(find.text('Ahizeye geç'), findsOneWidget);
      await tester.ensureVisible(find.text('Aramayı bitir'));
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'Android $mode selects a thread without opening or deleting it',
      (tester) async {
        narrow(tester);
        var opened = false;
        final now = DateTime.now();
        final message = SmsMessage(
          id: 'abc',
          threadId: '1',
          address: '123',
          contactName: '🌿 Uzun bir kişinin adı',
          body: 'Merhaba 👋',
          encrypted: '',
          direction: 'incoming',
          status: 'received',
          timestamp: now,
          createdAt: now,
        );
        final thread = SmsThread(
          address: message.address,
          contactName: message.contactName,
          messages: [message],
          displayName: message.contactName,
        );
        await tester.pumpWidget(
          shell(
            MobileSurface(
              index: 2,
              onTab: (_) {},
              connected: true,
              status: 'Bağlı',
              body: SelectableListScaffold<SmsThread>(
                items: [thread],
                itemKey: (row) => row.address,
                dateHeaderOf: (row) => row.lastMessage.timestamp,
                itemBuilder: (ctx, row, selecting, selected, toggle) =>
                    SmsThreadTile(
                      thread: row,
                      onTap: () => opened = true,
                      isSelecting: selecting,
                      isSelected: selected,
                      onTapSelect: toggle,
                    ),
                onDeleteSelected: (_, _) async => fail('unexpected delete'),
                clearAllLabel: 'Tümünü temizle',
                emptyMessage: '',
                selectModeTooltip: 'Mesajları seç',
                selectedCountLabel: (n) => '$n seçildi',
                deleteTooltip: 'Sil',
                deleteTitle: 'Silinsin mi?',
                deleteConfirm: (_) => 'Emin misin?',
                deletedMessage: 'Silindi',
              ),
            ),
            mode,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(MobileEntry), findsOneWidget);
        expect(find.text('Tümünü temizle'), findsOneWidget);
        await tester.tap(find.text('Seç'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Merhaba 👋'));
        await tester.pumpAndSettle();
        expect(find.text('1 seçildi'), findsOneWidget);
        expect(opened, isFalse);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

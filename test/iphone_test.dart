import 'dart:convert';
import 'dart:io';
import 'package:mirrorline/core/security/crypto_manager.dart';
import 'package:mirrorline/features/iphone/history.dart';
import 'package:mirrorline/features/iphone/wake.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:mirrorline/features/settings/iphone_pairing.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/features/iphone/client.dart';
import 'package:mirrorline/features/iphone/iphone_app.dart';
import 'package:mirrorline/features/iphone/wire.dart';
import 'package:mirrorline/shared/material.dart';

void main() {
  test('BLE uses a distinct key with the Android test vector', () {
    expect(
      base64Encode(bluetoothKey('A' * 64)),
      'FDzxxFNKYSWE3nuUFFCa80LCa9rkT85pJRvCBvdYR00=',
    );
  });

  test(
    'unconfirmed, expired, repeated and malformed hints never raise an alert',
    () {
      final queue = WakeQueue();
      final feed = Feed();
      const signal = '0123456789ABCDEF';
      const notice = {'signal': signal, 'kind': 'sms', 'id': 'a'};
      expect(queue.offer('invalid', 0), isFalse);
      expect(queue.resolve(notice, 5, feed, busy: false), '');
      expect(queue.offer(signal, 10), isTrue);
      expect(queue.offer(signal, 20), isFalse);
      expect(queue.resolve(notice, 30, feed, busy: false), 'sms');
      expect(queue.resolve(notice, 31, feed, busy: false), '');
      queue.clear();
      expect(queue.offer(signal, 100), isTrue);
      expect(queue.resolve(notice, 16100, feed, busy: false), '');
      for (var i = 0; i < 100; i++) {
        queue.offer(i.toString().padLeft(16, '0'), 20000);
      }
      expect(queue.pending(20100).length, 32);
    },
  );

  test(
    'only a confirmed, still-ringing call may promote a history row once',
    () {
      const signal = '0011223344556677';
      final queue = WakeQueue();
      final feed = Feed();
      feed.items['1/a'] = {'id': 'a', 'status': 'ringing'};
      final Json message = {
        'signal': signal,
        'kind': 'call',
        'id': 'a',
        'call': <String, dynamic>{'id': 'a', 'contact_name': 'Demo'},
      };
      expect(queue.check('a'), isTrue);
      expect(queue.offer(signal, 100), isTrue);
      expect(feed.ringing, isNull);
      expect(queue.resolve(message, 120, feed, busy: false), 'call');
      expect(feed.ringing, 'a');
      feed.ringing = null;
      expect(
        queue.resolve({...message, 'signal': ''}, 130, feed, busy: false),
        '',
      );
      expect(feed.ringing, isNull);
      queue.clear();
      queue.offer(signal, 100);
      queue.ended('a');
      expect(queue.resolve(message, 130, feed, busy: false), '');
      expect(feed.ringing, isNull);
      queue.clear();
      queue.check('a');
      expect(
        queue.resolve(
          {...message, 'signal': '', 'kind': ''},
          130,
          feed,
          busy: false,
        ),
        '',
      );
      expect(feed.ringing, isNull);
    },
  );

  final pin = 'A' * 64;
  final nonce = 'B' * 64;
  String qr(String host) => jsonEncode({
    'ml': 1,
    'hosts': [host],
    'nonce': nonce,
    'pin': pin,
  });

  test(
    'pairing rejects public addresses, hostnames, stale schemas and invalid pins',
    () {
      for (final bad in [
        '127.0.0.1',
        'example.org',
        '172.32.0.1',
        '8.8.8.8',
        '10.1.1.1:8080',
        '::1',
        '0.0.0.0',
      ]) {
        expect(() => PhoneLink.parse(qr(bad)), throwsFormatException);
      }
      expect(
        () => PhoneLink.parse(qr('192.168.1.10').replaceAll(pin, 'A')),
        throwsFormatException,
      );
      expect(() => PhoneLink.parse('{"ml":2}'), throwsFormatException);
    },
  );

  test('new grant uses a random credential, never persists the QR nonce', () {
    final link = PhoneLink.parse(qr('172.19.25.8'));
    final saved = link.remember('192.168.43.1');
    expect(saved, isNot(contains(nonce)));
    expect(link.token, isNot(PhoneLink.parse(qr('172.19.25.8')).token));
    final again = PhoneLink.parse(saved, saved: true);
    expect(again.proof, link.proof);
    expect(again.hosts.first, '192.168.43.1');
    expect(again.nonce, isNull);
  });

  test(
    'TLS framing accepts split headers, emoji and consecutive packets',
    () async {
      final message = {'op': 'sms', 'text': 'İyi ki varsın 🥰💙'};
      final a = packet(message);
      final b = packet({'op': 'ping'});
      final reader = Reader(
        Stream.fromIterable([
          a.sublist(0, 2),
          a.sublist(2, 7),
          Uint8List.fromList([...a.skip(7), ...b]),
        ]),
      );
      expect(await reader.message(), message);
      expect(await reader.message(), {'op': 'ping'});
      expect(
        Reader(
          Stream.value(Uint8List.fromList([255, 255, 255, 255])),
        ).message(),
        throwsFormatException,
      );
    },
  );

  test(
    'history never rings or resurrects deleted records and grants stay ephemeral',
    () {
      final feed = Feed();
      final past = {
        'type': 'call_history',
        'data': {
          'rows': [
            {'id': 'a', 'status': 'ringing', 'at': 1},
          ],
        },
      };
      feed.update(past);
      expect(feed.ringing, isNull);
      feed.update({
        'type': 'call_delete',
        'data': {
          'ids': ['a'],
        },
      });
      feed.update(past);
      expect(feed.items, isEmpty);
      feed.update({
        'type': 'call_incoming',
        'data': {'id': 'b', 'timestamp': 2},
      });
      expect(feed.ringing, 'b');
      feed.update({
        'type': 'call_status',
        'data': {'id': 'b', 'status': 'answered'},
      });
      expect(feed.ringing, isNull);
      feed.update({
        'type': 'notification_mirrored',
        'data': {'id': 'n', 'text': 'İyi günler', 'replyToken': 'temporary'},
      });
      expect(feed.replies, isNotEmpty);
      expect(jsonEncode(feed.items), isNot(contains('temporary')));
      feed.disconnected();
      expect(feed.replies, isEmpty);
    },
  );

  test('chunked messages, duplicate sync and per-category deletes', () {
    final feed = Feed();
    final bytes = utf8.encode(
      jsonEncode({
        'type': 'sms_history',
        'data': {
          'rows': [
            {'id': 'a', 'body': '☕️'},
          ],
        },
      }),
    );
    for (int i = 0; i < 2; i++) {
      for (int k = 0; k < bytes.length; k++) {
        feed.update({
          'type': 'history_fragment',
          'part': base64Encode([bytes[k]]),
          'last': k == bytes.length - 1,
        });
      }
    }
    expect(feed.items.length, 1);
    expect(feed.items['2/a']?['body'], '☕️');
    feed.update({
      'type': 'call_delete',
      'data': {
        'ids': ['a'],
      },
    });
    expect(feed.items, isNotEmpty);
    feed.update({
      'type': 'sms_delete',
      'data': {
        'ids': ['a'],
      },
    });
    expect(feed.items, isEmpty);
  });

  test(
    'encrypted offline history restores only within a pairing and cannot ring',
    () async {
      final dir = await Directory.systemTemp.createTemp('ml-phone-');
      addTearDown(() => dir.delete(recursive: true));
      final cache = PhoneHistory(
        directory: dir,
        key: CryptoManager.generateKey(),
      );
      final link = PhoneLink.parse(qr('10.1.1.2'));
      final feed = Feed();
      feed.update({
        'type': 'call_incoming',
        'data': {'id': 'a', 'contact_name': 'Ece'},
      });
      feed.update({
        'type': 'notification_mirrored',
        'data': {'id': 'b', 'replyToken': 'one-time-reply', 'text': 'deneme'},
      });
      await cache.store(link, 'Phone', 7, feed);
      final disk = await (dir.listSync().single as File).readAsString();
      expect(disk, isNot(contains('deneme')));
      final data = await cache.read(link);
      expect(data?['rows']['1/a']['title'], 'Ece');
      expect(data?['ringing'], isNull);
      expect(jsonEncode(data), isNot(contains('one-time-reply')));
      expect(await cache.read(PhoneLink.parse(qr('10.1.1.2'))), isNull);
      await cache.clear();
      expect(await cache.read(link), isNull);
    },
  );

  testWidgets(
    'source can add an iPhone independently and explicitly approves requested access',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 1100);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const native = MethodChannel('io.github.yildizib.mirrorline/telephony');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var stage = 0;
      messenger.setMockMethodCallHandler(native, (call) async {
        if (call.method == 'iosStatus') {
          return {
            'active': true,
            'paired': stage == 2,
            'online': stage == 2,
            'access': 3,
            if (stage == 1) ...{'generating': true, 'verify': 'A430B7'},
          };
        }
        if (call.method == 'iosPair') {
          expect(call.arguments['access'], '3');
          stage = 1;
        } else if (call.method == 'iosApprove') {
          expect(call.arguments['proof'], 'A430B7');
          stage = 2;
        }
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));
      await tester.pumpWidget(
        MaterialApp(
          theme: buildMirrorLineTheme(Brightness.light),
          home: IphonePairing(refreshSource: () async {}),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['QR kodu oluştur', 'Eşleşmeyi onayla']) {
        final button = find.text(label);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      expect(stage, 2);
      expect(find.text('iPhone bağlı'), findsOneWidget);
      expect(find.text('Bluetooth ile uyandır'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final bright in Brightness.values) {
    testWidgets('iPhone $bright welcome, paired feed, tabs, incoming call', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final demo = DemoPhone();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildMirrorLineTheme(bright),
          home: IphoneHome(client: demo),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('QR Tara'), findsOneWidget);
      demo.open();
      await tester.pumpAndSettle();
      expect(find.text('Ece 🦋'), findsOneWidget);
      await tester.tap(find.text('Ayarlar'));
      await tester.pumpAndSettle();
      expect(find.text('Mikrofonu hazırla'), findsOneWidget);
      expect(find.text('Bluetooth ile uyandır'), findsOneWidget);
      expect(demo.wakeEnabled, isFalse);
      demo.ring();
      await tester.pumpAndSettle();
      expect(find.text('Yanıtla'), findsOneWidget);
      expect(find.text('Reddet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

class DemoPhone extends PhoneClient {
  DemoPhone() {
    loading = false;
  }
  @override
  bool get paired => online;
  void open() {
    online = true;
    name = 'Galaxy A57';
    access = 7;
    feed.update({
      'type': 'sms_incoming',
      'data': {
        'id': 's',
        'contact_name': 'Ece 🦋',
        'body': 'Birazdan oradayım.',
        'address': '+905000000000',
      },
    });
    feed.update({'type': 'history_done'});
    notifyListeners();
  }

  void ring() {
    feed.update({
      'type': 'call_incoming',
      'data': {'id': '1', 'contact_name': 'Mert'},
    });
    notifyListeners();
  }
}

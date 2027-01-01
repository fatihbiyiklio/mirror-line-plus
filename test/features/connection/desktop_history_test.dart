import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/features/connection/desktop_history.dart';
import 'package:mirrorline/core/data/models/call_event.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/data/models/sms_message.dart';

void main() {
  final when = DateTime.fromMillisecondsSinceEpoch(123456789);
  SmsMessage sms(int i) => SmsMessage(
    id: 's$i',
    threadId: '',
    address: '123',
    body: 'merhaba',
    direction: 'incoming',
    status: 'received',
    encrypted: 'private',
    timestamp: when,
    createdAt: when,
  );
  NotificationEvent note(String pkg) => NotificationEvent(
    id: pkg,
    nativeId: 'local',
    packageName: pkg,
    title: 'Bildirim',
    text: 'test',
    encrypted: 'private',
    timestamp: when,
    createdAt: when,
  );
  test(
    'New connection exports original times and allowed history without live actions',
    () async {
      final packets = <String>[];
      final rows = <dynamic>[];
      await DesktopHistory(
        send: (type, payload) async {
          packets.add(type);
          expect(payload, isNot(contains('private')));
          expect(payload, isNot(contains('replyToken')));
          rows.addAll(jsonDecode(payload)['rows'] ?? []);
          return true;
        },
        watched: (name) => name == 'yes',
        calls: () async => [
          CallEvent(
            id: 'c',
            direction: 'incoming',
            number: '123',
            timestamp: when,
            encrypted: 'private',
            status: 'missed',
            createdAt: when,
          ),
        ],
        messages: () async => List.generate(325, sms),
        notifications: () async => [note('yes'), note('no')],
      ).run(7);
      expect(packets, [
        'call_history',
        ...List.filled(6, 'sms_history'),
        'notification_history',
        'history_done',
      ]);
      expect(rows, hasLength(327));
      expect(rows.every((e) => e['at'] == 123456789), isTrue);
      expect(rows.first['status'], 'missed');
      expect(rows.last['id'], 'yes');
    },
  );
  test(
    'Disabled categories are not queried, interrupted sessions cannot complete',
    () async {
      final packets = <String>[];
      await DesktopHistory(
        send: (type, body) async {
          packets.add(type);
          return false;
        },
        watched: (_) => false,
        calls: () => throw StateError('not allowed'),
        notifications: () => throw StateError('not allowed'),
        messages: () async => List.generate(220, sms),
      ).run(2);
      expect(packets, ['sms_history']);
    },
  );
  test('History loading errors send no completion marker', () async {
    final packets = <String>[];
    await DesktopHistory(
      send: (kind, payload) async {
        packets.add(kind);
        return true;
      },
      watched: (_) => false,
      calls: () => throw StateError('offline'),
    ).run(1);
    expect(packets, ['history_failed']);
  });
}

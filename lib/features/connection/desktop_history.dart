import 'dart:convert';

import 'package:mirrorline/core/data/daos/call_event_dao.dart';
import 'package:mirrorline/core/data/daos/notification_event_dao.dart';
import 'package:mirrorline/core/data/daos/sms_message_dao.dart';
import 'package:mirrorline/core/data/models/call_event.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/data/models/sms_message.dart';

typedef SendHistoryPage = Future<bool> Function(String type, String payload);

/// Fetch only the categories granted to this computer. A history row is
/// passive data: never an incoming-call command, SMS action or reply token.
class DesktopHistory {
  DesktopHistory({
    required this.send,
    required this.watched,
    Future<List<CallEvent>> Function()? calls,
    Future<List<SmsMessage>> Function()? messages,
    Future<List<NotificationEvent>> Function()? notifications,
  }) : _calls = calls ?? CallEventDao().getAll,
       _messages = messages ?? SmsMessageDao().getAll,
       _notifications = notifications ?? NotificationEventDao().getAll;

  final SendHistoryPage send;
  final bool Function(String package) watched;
  final Future<List<CallEvent>> Function() _calls;
  final Future<List<SmsMessage>> Function() _messages;
  final Future<List<NotificationEvent>> Function() _notifications;

  Future<bool> _pages(String kind, Iterable<Map<String, dynamic>> rows) async {
    final parts = <String>[];
    var bytes = 0;
    Future<bool> flush() async {
      if (parts.isEmpty) return true;
      final ok = await send(kind, '{"rows":[${parts.join(',')}]}');
      parts.clear();
      bytes = 0;
      return ok;
    }

    for (final item in rows) {
      final json = jsonEncode(item);
      final length = utf8.encode(json).length + 1;
      if (parts.length >= 64 || bytes + length > 96000) {
        if (!await flush()) return false;
      }
      parts.add(json);
      bytes += length;
    }
    return flush();
  }

  Future<void> run(int mask) async {
    if (mask < 0 || mask > 7) return;
    try {
      if (mask & 1 != 0) {
        final data = await _calls();
        if (!await _pages(
          'call_history',
          data.map(
            (e) => <String, dynamic>{
              'id': e.id,
              'at': e.timestamp.millisecondsSinceEpoch,
              'title': e.contactName.isNotEmpty ? e.contactName : e.number,
              'address': e.number,
              'status': e.status,
            },
          ),
        )) {
          return;
        }
      }
      if (mask & 2 != 0) {
        final data = await _messages();
        if (!await _pages(
          'sms_history',
          data.map(
            (e) => <String, dynamic>{
              'id': e.id,
              'at': e.timestamp.millisecondsSinceEpoch,
              'title': e.contactName.isNotEmpty ? e.contactName : e.address,
              'address': e.address,
              'body': e.body,
              'direction': e.direction,
              'status': e.status,
            },
          ),
        )) {
          return;
        }
      }
      if (mask & 4 != 0) {
        final data = await _notifications();
        final selected = data.where((e) => watched(e.packageName));
        if (!await _pages(
          'notification_history',
          selected.map(
            (e) => <String, dynamic>{
              'id': e.id,
              'at': e.timestamp.millisecondsSinceEpoch,
              'title': e.title.isEmpty ? e.displayName : e.title,
              'body': e.text,
              'app': e.displayName,
            },
          ),
        )) {
          return;
        }
      }
      await send('history_done', '{}');
    } catch (_) {
      await send('history_failed', '{}');
    }
  }
}

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:mirrorline/core/data/daos/notification_event_dao.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/network/message_protocol.dart';
import 'package:mirrorline/core/services/notification_service.dart';
import 'package:mirrorline/core/services/watched_apps_service.dart';
import 'package:mirrorline/core/telephony/telephony_channel.dart';
import 'package:mirrorline/features/connection/connection_facade.dart';
import 'package:uuid/uuid.dart';

final notificationFacadeProvider =
    StateNotifierProvider<NotificationFacade, List<NotificationEvent>>((ref) {
      final connectionFacade = ref.read(connectionFacadeProvider.notifier);
      return NotificationFacade(
        ref: ref,
        logger: Logger(),
        sendOrQueue: connectionFacade.sendOrQueue,
        notify: connectionFacade.notify,
        isSource: () => connectionFacade.isSource,
      );
    });

/// Built directly as a Facade (state + native/peer handling merged), per
/// issue #40 -- issue #39 already established this merged shape for
/// CallFacade/SmsFacade, so there's no reason to build an intermediate
/// pre-merge handler class here. Own top-level provider (not a private
/// field of ConnectionFacade) so NotificationsScreen/HomeFeedScreen can
/// watch it independently.
class NotificationFacade extends StateNotifier<List<NotificationEvent>> {
  final NotificationEventDao _dao = NotificationEventDao();
  final Ref _ref;
  final Logger _logger;
  final SendOrQueue _sendOrQueue;
  final ShowNotification _notify;
  final bool Function()? isSource;
  late Future<void> _pending;

  // Process a catch-up batch in wire order, including deletes after inserts.
  Future<void> _ordered(Future<void> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.catchError((Object e) {
      _logger.w('Notification update failed (${e.runtimeType})');
    });
    return next;
  }

  final _replyTokens = <String, String>{};

  String? tokenFor(String id) => _replyTokens[id];

  void revoke(String token) {
    final before = _replyTokens.length;
    _replyTokens.removeWhere((_, value) => token == value);
    if (before != _replyTokens.length) state = [...state];
  }

  Future<bool> replyToActive(
    String token,
    Object? packageName,
    Object? text,
  ) async {
    final watched = _ref.read(watchedAppsProvider.notifier);
    await watched.initialized;
    if (packageName is! String ||
        text is! String ||
        text.trim().isEmpty ||
        text.length > 2000 ||
        !watched.isWatched(packageName)) {
      return false;
    }
    return TelephonyChannel.invokeAction('replyToNotification', {
      'packageName': packageName,
      'token': token,
      'text': text,
    });
  }

  NotificationFacade({
    required this._ref,
    required this._logger,
    required this._sendOrQueue,
    required this._notify,
    this.isSource,
  }) : super([]) {
    _pending = load();
  }

  // -----------------------------------------------------------------------
  // State
  // -----------------------------------------------------------------------

  Future<void> load() async {
    state = await _dao.getAll();
  }

  Future<List<NotificationEvent>> loadRecent({
    required int limit,
    DateTime? since,
  }) async {
    return _dao.getRecent(limit: limit, since: since);
  }

  Future<List<NotificationEvent>> loadOlder({
    required int limit,
    required int offset,
    DateTime? before,
  }) async {
    return _dao.getOlder(limit: limit, offset: offset, before: before);
  }

  Future<void> add(NotificationEvent event) async {
    await _dao.insert(event);
    final exists = state.any((e) => e.id == event.id);
    state = exists
        ? state.map((e) => e.id == event.id ? event : e).toList()
        : [event, ...state];
  }

  Future<void> removeByNativeId(String packageName, String nativeId) async {
    bool matches(NotificationEvent e) =>
        e.packageName == packageName && e.nativeId == nativeId;
    NotificationEvent? target;
    for (final e in state) {
      if (matches(e)) {
        target = e;
        break;
      }
    }
    await _dao.deleteByNativeId(packageName, nativeId);
    state = state.where((e) => !matches(e)).toList();
    if (target != null) {
      try {
        // Must match the id _notify() used when showing it (nativeId's
        // hash, not the local event id) or the wrong OS notification --
        // or none -- gets cancelled.
        await NotificationService.cancel(target.nativeId.hashCode & 0x7fffffff);
      } catch (e) {
        _logger.e('Failed to cancel mirrored notification: $e');
      }
    }
  }

  // Pre-0.9.1 handsets generated an unrelated local UUID per copy.
  // Match those only by the exact mirrored fields, never by app or native key alone.
  static String _legacy(NotificationEvent event) => base64Url.encode(
    sha256
        .convert(
          utf8.encode(
            jsonEncode([
              event.packageName,
              event.nativeId,
              event.timestamp.millisecondsSinceEpoch,
              event.title,
              event.text,
            ]),
          ),
        )
        .bytes,
  );

  Future<void> removeMany(Iterable<String> ids) {
    final snapshot = ids.toSet();
    return _ordered(() async {
      final source = isSource?.call() ?? false;
      final events = state.where((e) => snapshot.contains(e.id)).toList();
      await _deleteLocal(snapshot, cancel: !source);
      if (!source) return;
      for (var i = 0; i < events.length; i += 100) {
        final batch = events.skip(i).take(100);
        await _sendOrQueue(MessageTypes.notificationDelete, {
          'ids': batch.map((e) => e.id).toList(),
          'legacy': batch.map(_legacy).toList(),
        });
      }
    });
  }

  Future<void> _deleteLocal(Set<String> ids, {required bool cancel}) async {
    if (ids.isEmpty) return;
    final latest = <String, String>{};
    if (cancel) {
      for (final e in state) {
        latest.putIfAbsent(e.nativeId, () => e.id);
      }
    }
    await _dao.deleteMany(ids);
    _replyTokens.removeWhere((key, _) => ids.contains(key));
    state = state.where((e) => !ids.contains(e.id)).toList();
    for (final entry in latest.entries) {
      if (!ids.contains(entry.value)) continue;
      try {
        await NotificationService.cancel(entry.key.hashCode & 0x7fffffff);
      } catch (_) {
        _logger.w('Could not remove local notification banner');
      }
    }
  }

  /// Reset is local to this installation.
  Future<void> removeAll() async {
    await _dao.deleteAll();
    _replyTokens.clear();
    state = [];
  }

  /// Sends a synthetic notification-mirrored message, bypassing
  /// handleNativeEvent's native-map/self-package/watched-apps gating --
  /// for the Settings diagnostics "Run Tests" button (issue #42), which
  /// needs to broadcast a fake event regardless of watched-apps state.
  /// Uses a fixed synthetic packageName so repeated test runs group
  /// together under one recognizable "app" on the receiving device,
  /// distinct from any real installed app. Not persisted locally on the
  /// sending device, matching CallFacade.sendCallNotification/
  /// SmsFacade.sendSmsNotification -- the sender doesn't get a mirrored
  /// copy of its own outgoing event.
  Future<bool> sendTestNotification({
    required String appName,
    required String title,
    required String text,
  }) {
    final nativeId = const Uuid().v4();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return _sendOrQueue(MessageTypes.notificationMirrored, {
      'nativeId': nativeId,
      'packageName': 'mirrorline.diagnostics.test',
      'appName': appName,
      'title': title,
      'text': text,
      'timestamp': timestamp,
    });
  }

  // -----------------------------------------------------------------------
  // Native events (Source device only)
  // -----------------------------------------------------------------------

  Future<void> handleNativeEvent(
    Map<dynamic, dynamic> data, {
    required String id,
    required DateTime now,
  }) async {
    final packageName = (data['packageName'] as String?) ?? 'unknown';
    if (packageName == 'io.github.yildizib.mirrorline') return;
    // Read live, not captured at construction -- the watched set can
    // change any time via the Watched Apps screen.
    final watched = _ref.read(watchedAppsProvider.notifier);
    await watched.initialized;
    if (!watched.isWatched(packageName)) {
      return;
    }

    final appName = (data['appName'] as String?) ?? packageName;
    final title = (data['title'] as String?) ?? '';
    final text = (data['text'] as String?) ?? '';
    final timestamp = (data['timestamp'] as int?) ?? now.millisecondsSinceEpoch;
    // Native's own stable per-notification key (sbn.key), not the
    // generated message id -- lets a dismissal on the source device match
    // back to the right stored event.
    final nativeId = (data['id'] as String?) ?? id;

    final event = NotificationEvent(
      id: id,
      nativeId: nativeId,
      packageName: packageName,
      appName: appName,
      title: title,
      text: text,
      encrypted: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp),
      createdAt: now,
    );
    await add(event);
    await _sendOrQueue(MessageTypes.notificationMirrored, {
      'id': id,
      if (data['replyToken'] is String) 'replyToken': data['replyToken'],
      'nativeId': nativeId,
      'packageName': packageName,
      'appName': appName,
      'title': title,
      'text': text,
      'timestamp': timestamp,
    });
  }

  Future<void> handleNativeRemoval(Map<dynamic, dynamic> data) async {
    final token = data['token'];
    if (token is String) {
      await _ref.read(connectionFacadeProvider.notifier).expireReply(token);
    }
  }

  // -----------------------------------------------------------------------
  // Incoming peer messages (Main-device side)
  // -----------------------------------------------------------------------

  Future<void> handleIncomingMessage(
    String type,
    Map<String, dynamic> payload,
    MirrorMessage message,
    DateTime now,
  ) => _ordered(() async {
    if (isSource?.call() == true) return;
    switch (type) {
      case MessageTypes.notificationDelete:
        final ids = payload['ids'];
        if (ids is! List || ids.isEmpty || ids.length > 100) return;
        final shared = ids
            .whereType<String>()
            .map((id) => 'source:$id')
            .toSet();
        final previous = payload['legacy'];
        final legacy = previous is List && previous.length == ids.length
            ? previous.whereType<String>().toSet()
            : <String>{};
        await _deleteLocal({
          for (final e in state)
            if (shared.contains(e.id) ||
                (!e.id.startsWith('source:') &&
                    legacy.isNotEmpty &&
                    legacy.contains(_legacy(e))))
              e.id,
        }, cancel: true);
        break;
      case MessageTypes.notificationMirrored:
        final sourceId = payload['id'];
        final packageName = payload['packageName'] as String? ?? 'unknown';
        final appName = payload['appName'] as String? ?? packageName;
        final title = payload['title'] as String? ?? '';
        final text = payload['text'] as String? ?? '';
        final nativeId = payload['nativeId'] as String? ?? message.id;
        final event = NotificationEvent(
          id: sourceId is String && sourceId.isNotEmpty
              ? 'source:$sourceId'
              : const Uuid().v4(),
          nativeId: nativeId,
          packageName: packageName,
          appName: appName,
          title: title,
          text: text,
          encrypted: message.payload,
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            payload['timestamp'] as int? ?? now.millisecondsSinceEpoch,
          ),
          createdAt: now,
        );
        final token = payload['replyToken'];
        if (token is String && token.isNotEmpty) _replyTokens[event.id] = token;
        await add(event);
        await _notify(
          id: nativeId.hashCode & 0x7fffffff,
          title: appName,
          body: (title.isNotEmpty && title != appName) ? '$title: $text' : text,
          payload: NotificationPayload(
            type: 'mirrored_notification',
            id: event.id,
          ),
        );
        break;

      case MessageTypes.notificationRemoved:
        final expired = payload['token'];
        if (expired is String) revoke(expired);
        break;

      default:
        _logger.i('NotificationFacade: unhandled message type $type');
    }
  });
}

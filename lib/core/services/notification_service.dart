import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mirrorline/core/telephony/telephony_channel.dart';

/// Payload carried by a local notification, so a tap can deep-link the user
/// to the right place: the calls list, a specific SMS thread, or a
/// mirrored-notification's group detail screen.
///
/// Encoded as a JSON string because flutter_local_notifications only accepts
/// a single nullable `String?` payload.
@immutable
class NotificationPayload {
  /// 'call' | 'sms' | 'mirrored_notification'
  final String type;

  /// The call/SMS/notification id -- used to scroll to / highlight the
  /// relevant row, or (for mirrored_notification) to look up the event's
  /// packageName for group-detail navigation.
  final String? id;

  /// For SMS, the address (thread key) to open. Calls/notifications don't
  /// use this.
  final String? address;

  // Delivery hint only. Tapping a notification never replays the alert.
  final bool silent;
  const NotificationPayload({
    required this.type,
    this.id,
    this.address,
    this.silent = false,
  });

  String? encode() {
    return jsonEncode({
      'type': type,
      if (id != null) 'id': id,
      if (address != null) 'address': address,
    });
  }

  static NotificationPayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final type = map['type'] as String?;
      if (type == null) return null;
      return NotificationPayload(
        type: type,
        id: map['id'] as String?,
        address: map['address'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}

/// A tap target produced by a notification -- the UI layer listens to this
/// and navigates accordingly (switch tab, open an SMS thread, etc.).
class NotificationNavigationRequest {
  final NotificationPayload payload;

  NotificationNavigationRequest(this.payload);
}

/// Singleton bridge between notification taps (which arrive on a background
/// isolate callback with no BuildContext) and the widget tree. HomeScreen
/// listens to [requests] and consumes them on its next build.
class NotificationRouter {
  NotificationRouter._();
  static final NotificationRouter instance = NotificationRouter._();

  final ValueNotifier<NotificationNavigationRequest?> requests =
      ValueNotifier<NotificationNavigationRequest?>(null);

  void dispatch(NotificationPayload payload) {
    requests.value = NotificationNavigationRequest(payload);
  }

  void consume() {
    requests.value = null;
  }
}

class NotificationService {
  static const calls = AndroidNotificationChannel(
    'ml_calls',
    'Aramalar / Calls',
    importance: Importance.max,
    sound: UriAndroidNotificationSound('content://settings/system/ringtone'),
    audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
  );
  static const sms = AndroidNotificationChannel(
    'ml_sms',
    'SMS',
    importance: Importance.high,
  );
  static const messages = AndroidNotificationChannel(
    'ml_messages',
    'Uygulama bildirimleri / App notifications',
    importance: Importance.high,
  );

  static AndroidNotificationChannel channel(String? type) => switch (type) {
    'call' => calls,
    'sms' => sms,
    _ => messages,
  };

  static Future<bool> openSound(String type) async {
    final target = channel(type);
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(target);
    return TelephonyChannel.invokeAction('openSoundChannel', {'id': target.id});
  }

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Called by the platform when the user taps a notification. Forwards the
  /// payload (if we recognize it) to [NotificationRouter] so the running
  /// app can deep-link to the right screen.
  static void _onResponse(NotificationResponse response) {
    final payload = NotificationPayload.decode(response.payload);
    if (payload == null) return;
    NotificationRouter.instance.dispatch(payload);
  }

  static Future<void> init() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onResponse,
    );
  }

  static Future<void> show({
    required int id,
    required String title,
    required String body,
    NotificationPayload? payload,
  }) async {
    final target = channel(payload?.type);
    final androidDetails = AndroidNotificationDetails(
      target.id,
      target.name,
      importance: target.importance,
      sound: target.sound,
      audioAttributesUsage: target.audioAttributesUsage,
      onlyAlertOnce: payload?.type == 'call',
      silent: payload?.silent ?? false,
      category: payload?.type == 'call'
          ? AndroidNotificationCategory.call
          : AndroidNotificationCategory.message,
      priority: Priority.high,
      showWhen: true,
    );

    const iosDetails = DarwinNotificationDetails();
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload?.encode(),
    );
  }

  static Future<void> cancel(int id) => _plugin.cancel(id: id);

  static Future<void> cancelAll() => _plugin.cancelAll();
}

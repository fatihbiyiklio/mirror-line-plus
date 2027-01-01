import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mirrorline/core/data/models/peer.dart';
import 'package:mirrorline/core/services/notification_service.dart';
import 'package:mirrorline/core/services/watched_apps_service.dart';
import 'package:mirrorline/features/connection/live_actions.dart';
import 'package:mirrorline/features/notifications/notification_facade.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Notifications extends NotificationFacade {
  _Notifications(Ref ref)
    : super(
        ref: ref,
        logger: Logger(),
        sendOrQueue: (_, _) async => false,
        notify:
            ({required id, required title, required body, payload}) async {},
      );
  @override
  Future<void> load() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'first reply waits for app selection and revocation takes effect immediately',
    () async {
      SharedPreferences.setMockInitialValues({
        'watched_packages_migrated': true,
        'watched_packages': <String>['com.whatsapp'],
      });
      final container = ProviderContainer(
        overrides: [
          notificationFacadeProvider.overrideWith((ref) => _Notifications(ref)),
        ],
      );
      addTearDown(container.dispose);
      const channel = MethodChannel('io.github.yildizib.mirrorline/telephony');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final notifications = container.read(notificationFacadeProvider.notifier);
      expect(
        await notifications.replyToActive('token', 'com.whatsapp', 'hello'),
        isTrue,
      );
      expect(calls.single.method, 'replyToNotification');
      expect(calls.single.arguments['token'], 'token');
      await container
          .read(watchedAppsProvider.notifier)
          .setWatched('com.whatsapp', false);
      expect(
        await notifications.replyToActive('token', 'com.whatsapp', 'again'),
        isFalse,
      );
      expect(calls, hasLength(1));
    },
  );
  test('different sounds are independently configurable', () {
    expect(
      {
        'call',
        'sms',
        'mirrored_notification',
      }.map((t) => NotificationService.channel(t).id).toSet(),
      {'ml_calls', 'ml_sms', 'ml_messages'},
    );
    expect(NotificationService.channel('call').sound, isNotNull);
    expect(NotificationService.channel(null).id, 'ml_messages');
  });

  test(
    'answer and reply consent is separate, source only and scoped to peer identity',
    () async {
      SharedPreferences.setMockInitialValues({});
      final peer = Peer(
        id: 'id',
        deviceName: 'Galaxy',
        role: 'source',
        ip: '192.168.1.2',
        port: 45678,
        key: 'test',
        publicKey: 'remote',
        createdAt: DateTime(2026),
      );
      expect(await LiveAccess.allowed(peer, LiveAction.answer), false);
      expect(await LiveAccess.sharedOnly(peer), false);
      expect(await LiveAccess.preferShared(peer, true), true);
      expect(await LiveAccess.sharedOnly(peer), true);
      expect(
        await LiveAccess.sharedOnly(peer.copyWith(publicKey: 'other')),
        false,
      );
      expect(
        await LiveAccess.preferShared(peer.copyWith(role: 'main'), true),
        false,
      );
      await LiveAccess.set(peer, LiveAction.answer, true);
      expect(await LiveAccess.allowed(peer, LiveAction.answer), true);
      expect(await LiveAccess.allowed(peer, LiveAction.voice), false);
      await LiveAccess.set(peer, LiveAction.voice, true);
      expect(await LiveAccess.allowed(peer, LiveAction.voice), true);
      expect(
        await LiveAccess.allowed(
          peer.copyWith(publicKey: 'other'),
          LiveAction.voice,
        ),
        false,
      );
      expect(await LiveAccess.allowed(peer, LiveAction.reply), false);
      expect(
        await LiveAccess.allowed(
          peer.copyWith(role: 'main'),
          LiveAction.answer,
        ),
        false,
      );
      expect(
        await LiveAccess.allowed(
          peer.copyWith(publicKey: 'other'),
          LiveAction.answer,
        ),
        false,
      );
      await LiveAccess.clear(peer);
      expect(await LiveAccess.sharedOnly(peer), false);
      expect(await LiveAccess.allowed(peer, LiveAction.answer), false);
      expect(await LiveAccess.allowed(peer, LiveAction.voice), false);
    },
  );

  test(
    'only matching acknowledgement succeeds, including fast responses',
    () async {
      final live = LiveActions();
      final result = await live.request(
        LiveAction.reply,
        'token',
        (data) async {
          expect(data['text'], 'Merhaba');
          expect(data['target'], 'token');
          expect(data['action'], 'reply');
          live.receive({'requestId': 'wrong', 'result': 'disabled'});
          live.receive({'requestId': data['requestId'], 'result': 'submitted'});
          return true;
        },
        packageName: 'com.whatsapp',
        text: 'Merhaba',
      );
      expect(result, ActionResult.submitted);
    },
  );

  test('lost connection and duplicate taps never replay a command', () async {
    final live = LiveActions();
    int count = 0;
    Future<bool> send(Map<String, dynamic> payload) async {
      count++;
      return true;
    }

    final first = live.request(LiveAction.answer, 'call', send);
    expect(
      await live.request(LiveAction.answer, 'call', send),
      ActionResult.unavailable,
    );
    live.disconnect();
    expect(await first, ActionResult.unknown);
    expect(count, 1);
  });

  test(
    'a voice offer belongs to one live request and is not retried',
    () async {
      final live = LiveActions();
      var count = 0;
      const offer = 'MLS1:192.168.1.2:54321:pin:token';
      Future<bool> send(Map<String, dynamic> data) async {
        count++;
        expect(data['action'], 'voice');
        expect(data['target'], 'active');
        expect(data['offer'], offer);
        return true;
      }

      final first = live.request(
        LiveAction.voice,
        'active',
        send,
        offer: offer,
      );
      expect(
        await live.request(LiveAction.voice, 'active', send, offer: offer),
        ActionResult.unavailable,
      );
      live.disconnect();
      expect(await first, ActionResult.unknown);
      expect(count, 1);
    },
  );

  test('missing and oversized offers never start an answer', () async {
    for (final offer in [null, '', 'invalid', 'MLS1:${"a" * 161}']) {
      expect(
        await LiveActions().request(
          LiveAction.voice,
          'call',
          (_) async => fail('unexpected send'),
          offer: offer,
        ),
        ActionResult.unavailable,
      );
    }
  });

  test('invalid replies never reach the socket', () async {
    for (final text in ['', '  ', 'a' * 2001]) {
      final result = await LiveActions().request(
        LiveAction.reply,
        'token',
        (payload) async => fail('unexpected send'),
        packageName: 'example',
        text: text,
      );
      expect(result, ActionResult.unavailable);
    }
  });

  test('timeout is ambiguous, never success, and never retries', () async {
    var sent = 0;
    final result = await LiveActions(timeout: const Duration(milliseconds: 5))
        .request(LiveAction.answer, 'id', (payload) async {
          sent++;
          return true;
        });
    expect(result, ActionResult.unknown);
    expect(sent, 1);
  });
}

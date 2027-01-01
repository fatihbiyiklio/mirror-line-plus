// AppDatabase resolves its file path via path_provider and
// WatchedAppsNotifier persists via shared_preferences -- both need a
// platform implementation even in plain `flutter_test` unit tests, faked
// here the same way known_network_dao_test.dart fakes path_provider and
// database_migration_test.dart fakes sqflite via sqflite_common_ffi.
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mirrorline/core/data/database.dart';
import 'package:mirrorline/core/network/message_protocol.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/services/watched_apps_service.dart';
import 'package:mirrorline/features/notifications/notification_facade.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakePathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProviderPlatform(this._path);
  final String _path;

  @override
  Future<String?> getApplicationDocumentsPath() async => _path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp(
      'mirrorline_notification_facade_test',
    );
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    await AppDatabase.instance.close();
    await tempDir.delete(recursive: true);
  });

  ProviderContainer buildContainer(
    List<MapEntry<String, Map<String, dynamic>>> sent, {
    bool source = false,
  }) {
    final container = ProviderContainer(
      overrides: [
        notificationFacadeProvider.overrideWith(
          (ref) => NotificationFacade(
            ref: ref,
            logger: Logger(),
            isSource: () => source,
            sendOrQueue: (type, payload) async {
              sent.add(MapEntry(type, payload));
              return true;
            },
            notify:
                ({
                  required id,
                  required title,
                  required body,
                  payload,
                }) async {},
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test(
    'Source deletes are scoped, ordered, compatible and never echoed',
    () async {
      final sent = <MapEntry<String, Map<String, dynamic>>>[];
      final source = buildContainer(sent, source: true);
      final original = source.read(notificationFacadeProvider.notifier);
      final watched = source.read(watchedAppsProvider.notifier);
      await original.load();
      await watched.initialized;
      await watched.setWatched('messenger', true);
      final now = DateTime.now();
      await original.handleNativeEvent(
        {
          'packageName': 'messenger',
          'id': 'native',
          'text': 'example',
          'replyToken': 'old',
        },
        id: 'a',
        now: now,
      );
      final data = sent.single.value;
      expect(data['id'], 'a');
      await original.removeMany(['a']);
      expect(sent.last.key, MessageTypes.notificationDelete);
      expect(sent.last.value['ids'], ['a']);
      expect(sent.last.value.toString(), isNot(contains('example')));
      final message = MirrorMessage(
        type: 'test',
        id: 'm',
        timestamp: 0,
        payload: 'encrypted',
      );
      await original.handleIncomingMessage(
        MessageTypes.notificationMirrored,
        data,
        message,
        now,
      );
      expect(original.state, isEmpty);
      final echo = <MapEntry<String, Map<String, dynamic>>>[];
      final receiver = buildContainer(
        echo,
      ).read(notificationFacadeProvider.notifier);
      final legacy = Map<String, dynamic>.of(data)..remove('id');
      await Future.wait([
        receiver.handleIncomingMessage(
          MessageTypes.notificationMirrored,
          legacy,
          message,
          now,
        ),
        receiver.handleIncomingMessage(
          MessageTypes.notificationMirrored,
          data,
          message,
          now,
        ),
        receiver.handleIncomingMessage(
          MessageTypes.notificationMirrored,
          {...data, 'id': 'b', 'replyToken': 'new'},
          message,
          now,
        ),
        receiver.handleIncomingMessage(
          sent.last.key,
          sent.last.value,
          message,
          now,
        ),
        receiver.handleIncomingMessage(
          sent.last.key,
          sent.last.value,
          message,
          now,
        ),
      ]);
      expect(receiver.tokenFor('source:a'), isNull);
      expect(receiver.tokenFor('source:b'), 'new');
      await receiver.load();
      expect(receiver.state.single.id, 'source:b');
      await receiver.removeMany(['source:b']);
      expect(receiver.state, isEmpty);
      expect(echo, isEmpty);
    },
  );

  test('handleNativeEvent is a no-op when the package is unwatched', () async {
    final sent = <MapEntry<String, Map<String, dynamic>>>[];
    final container = buildContainer(sent);
    final facade = container.read(notificationFacadeProvider.notifier);
    final watchedApps = container.read(watchedAppsProvider.notifier);

    // Both classes' constructors kick off a fire-and-forget initial
    // load; awaiting the same (idempotent) method explicitly here makes
    // the test deterministic instead of racing the container's disposal
    // in tearDown against whichever finishes last. In tests the
    // watched-apps migration seeds nothing (native getInstalledApps()
    // throws MissingPluginException, caught, returns []) -- every
    // package starts unwatched by default.
    await facade.load();
    await watchedApps.load();

    await facade.handleNativeEvent(
      {
        'packageName': 'com.example.unwatched',
        'appName': 'Unwatched App',
        'title': 'Hi',
        'text': 'there',
        'id': 'native-1',
      },
      id: 'evt-1',
      now: DateTime.now(),
    );

    expect(facade.state, isEmpty);
    expect(sent, isEmpty);
  });

  test(
    'a native dismissal is ignored -- the stored event is kept (issue #59)',
    () async {
      final sent = <MapEntry<String, Map<String, dynamic>>>[];
      final container = buildContainer(sent);
      final facade = container.read(notificationFacadeProvider.notifier);
      // See the explicit-load comment in the test above -- same reasoning.
      await facade.load();

      // Seed directly via add() (bypasses the watched-package gate, which
      // is already covered by the test above) so this test only exercises
      // dismissal: native removal is now a no-op, the event must remain.
      await facade.add(
        NotificationEvent(
          id: 'evt-1',
          nativeId: 'native-1',
          packageName: 'com.example.chat',
          appName: 'Chat',
          title: 'New message',
          text: 'Hello',
          encrypted: '',
          timestamp: DateTime.now(),
          createdAt: DateTime.now(),
        ),
      );
      expect(facade.state, hasLength(1));

      await facade.handleNativeRemoval({
        'packageName': 'com.example.chat',
        'id': 'native-1',
      });

      // Event must still be present -- native removals no longer delete.
      expect(facade.state, hasLength(1));
      expect(
        sent.any((e) => e.key == 'notification_removed'),
        isFalse,
        reason: 'no notificationRemoved peer message should be queued',
      );
    },
  );

  test(
    'sendTestNotification sends regardless of watched-apps state and does not persist locally',
    () async {
      final sent = <MapEntry<String, Map<String, dynamic>>>[];
      final container = buildContainer(sent);
      final facade = container.read(notificationFacadeProvider.notifier);
      final watchedApps = container.read(watchedAppsProvider.notifier);
      await facade.load();
      await watchedApps.load();

      // No packages watched (default in tests) -- sendTestNotification
      // must not be gated by this, unlike handleNativeEvent.
      expect(watchedApps.isWatched('mirrorline.diagnostics.test'), isFalse);

      final delivered = await facade.sendTestNotification(
        appName: 'Test App',
        title: 'Test Title',
        text: 'Test body',
      );

      expect(delivered, isTrue);
      expect(
        facade.state,
        isEmpty,
        reason: 'sender does not get a local copy of its own test event',
      );
      final message = sent.singleWhere((e) => e.key == 'notification_mirrored');
      expect(message.value['packageName'], 'mirrorline.diagnostics.test');
      expect(message.value['appName'], 'Test App');
      expect(message.value['title'], 'Test Title');
      expect(message.value['text'], 'Test body');
    },
  );
}

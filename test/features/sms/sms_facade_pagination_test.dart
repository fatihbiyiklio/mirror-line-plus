import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mirrorline/core/data/database.dart';
import 'package:mirrorline/core/data/models/sms_message.dart';
import 'package:mirrorline/core/network/message_protocol.dart';
import 'package:mirrorline/core/services/notification_service.dart';
import 'package:mirrorline/features/sms/sms_facade.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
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
      'mirrorline_sms_facade_test',
    );
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
  });

  tearDown(() async {
    await AppDatabase.instance.close();
    await tempDir.delete(recursive: true);
  });

  ProviderContainer buildContainer({
    bool source = false,
    List<MapEntry<String, Map<String, dynamic>>>? sent,
  }) {
    final container = ProviderContainer(
      overrides: [
        smsFacadeProvider.overrideWith((ref) {
          return SmsFacade(
            ref: ref,
            logger: Logger(),
            isSource: () => source,
            sendOrQueue: (type, payload) async {
              sent?.add(MapEntry(type, payload));
              return true;
            },
            notify:
                ({
                  required int id,
                  required String title,
                  required String body,
                  NotificationPayload? payload,
                }) async {},
          );
        }),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  SmsMessage makeMessage({
    required String id,
    required DateTime timestamp,
    String threadId = 't1',
  }) {
    return SmsMessage(
      id: id,
      threadId: threadId,
      address: '+15555550100',
      contactName: 'Test',
      body: 'hello',
      encrypted: '',
      direction: 'incoming',
      status: 'received',
      timestamp: timestamp,
      createdAt: timestamp,
    );
  }

  test(
    'Clear sms history propagates only a confirmed snapshot from source',
    () async {
      final sent = <MapEntry<String, Map<String, dynamic>>>[];
      final f = buildContainer(
        source: true,
        sent: sent,
      ).read(smsFacadeProvider.notifier);
      await f.load();
      final now = DateTime.now();
      await f.add(makeMessage(id: 'old', timestamp: now));
      await f.add(
        makeMessage(id: 'live', timestamp: now).copyWith(status: 'pending'),
      );
      final snapshot = f.clearableIds;
      expect(snapshot, {'old'});
      await f.add(makeMessage(id: 'later', timestamp: now));
      await f.clearHistory(snapshot);
      expect(sent.single.key, MessageTypes.smsDelete);
      expect(sent.single.value, {
        'ids': ['old'],
      });
      expect(f.state.map((e) => e.id), unorderedEquals(['live', 'later']));
      final m = MirrorMessage(
        id: 'm',
        timestamp: 1,
        type: MessageTypes.smsDelete,
        payload: 'encrypted',
      );
      await f.handleIncomingMessage(
        m.type,
        {
          'ids': ['later'],
        },
        m,
        now,
      );
      expect(f.state, hasLength(2));
      final receiver = buildContainer(
        sent: sent,
      ).read(smsFacadeProvider.notifier);
      await receiver.load();
      await receiver.add(makeMessage(id: 'old', timestamp: now));
      await receiver.handleIncomingMessage(m.type, sent.single.value, m, now);
      await receiver.handleIncomingMessage(m.type, sent.single.value, m, now);
      await receiver.load();
      expect(
        receiver.state.map((e) => e.id),
        unorderedEquals(['live', 'later']),
      );
      await receiver.clearHistory(receiver.clearableIds);
      expect(receiver.state.single.id, 'live');
      expect(sent, hasLength(1));
    },
  );

  test('loadRecent returns newest-first with limit', () async {
    final container = buildContainer();
    final facade = container.read(smsFacadeProvider.notifier);

    final base = DateTime(2025, 1, 1, 12);
    for (var i = 0; i < 30; i++) {
      await facade.add(
        makeMessage(
          id: 'm$i',
          timestamp: base.add(Duration(minutes: i)),
        ),
      );
    }

    final recent = await facade.loadRecent(limit: 10);
    expect(recent.length, 10);
    expect(recent.first.id, 'm29');
  });

  test('loadRecent filters by since', () async {
    final container = buildContainer();
    final facade = container.read(smsFacadeProvider.notifier);

    await facade.add(makeMessage(id: 'old', timestamp: DateTime(2025, 6, 1)));
    await facade.add(
      makeMessage(id: 'yesterday', timestamp: DateTime(2025, 6, 14, 9)),
    );
    await facade.add(
      makeMessage(id: 'today', timestamp: DateTime(2025, 6, 15, 8)),
    );

    final since = DateTime(2025, 6, 14);
    final recent = await facade.loadRecent(limit: 100, since: since);
    expect(recent.length, 2);
    expect(recent.map((e) => e.id).toList(), ['today', 'yesterday']);
  });

  test('loadOlder paginates with offset', () async {
    final container = buildContainer();
    final facade = container.read(smsFacadeProvider.notifier);

    final base = DateTime(2025, 1, 1, 12);
    for (var i = 0; i < 50; i++) {
      await facade.add(
        makeMessage(
          id: 'm$i',
          timestamp: base.add(Duration(minutes: i)),
        ),
      );
    }

    final page1 = await facade.loadOlder(limit: 10, offset: 0);
    expect(page1.length, 10);
    expect(page1.first.id, 'm49');

    final page2 = await facade.loadOlder(limit: 10, offset: 10);
    expect(page2.length, 10);
    expect(page2.first.id, 'm39');
  });

  test('loadRecentByThread returns newest 25 sorted ASC', () async {
    final container = buildContainer();
    final facade = container.read(smsFacadeProvider.notifier);

    final base = DateTime(2025, 1, 1, 12);
    for (var i = 0; i < 30; i++) {
      await facade.add(
        makeMessage(
          id: 'm$i',
          timestamp: base.add(Duration(minutes: i)),
          threadId: 't1',
        ),
      );
    }

    final recent = await facade.loadRecentByThread(threadId: 't1', limit: 25);
    expect(recent.length, 25);
    expect(recent.first.id, 'm5');
    expect(recent.last.id, 'm29');
  });

  test('loadOlderByThread returns next 25 older messages sorted ASC', () async {
    final container = buildContainer();
    final facade = container.read(smsFacadeProvider.notifier);

    final base = DateTime(2025, 1, 1, 12);
    for (var i = 0; i < 30; i++) {
      await facade.add(
        makeMessage(
          id: 'm$i',
          timestamp: base.add(Duration(minutes: i)),
          threadId: 't1',
        ),
      );
    }

    final older = await facade.loadOlderByThread(
      threadId: 't1',
      limit: 25,
      offset: 25,
    );
    expect(older.length, 5);
    expect(older.first.id, 'm0');
    expect(older.last.id, 'm4');
  });

  test(
    'sendReplySms persists pending before requesting transmission',
    () async {
      late SmsFacade facade;
      final container = ProviderContainer(
        overrides: [
          smsFacadeProvider.overrideWith((ref) {
            facade = SmsFacade(
              ref: ref,
              logger: Logger(),
              isSource: () => false,
              sendOrQueue: (type, payload) async {
                expect(type, MessageTypes.smsOutgoing);
                expect(facade.state.single.id, 'reply');
                expect(facade.state.single.status, 'pending');
                final stored = await facade.loadRecentByAddress(
                  address: '+111',
                  limit: 1,
                );
                expect(stored.single.status, 'pending');
                return true;
              },
              notify:
                  ({
                    required int id,
                    required String title,
                    required String body,
                    NotificationPayload? payload,
                  }) async {},
            );
            return facade;
          }),
        ],
      );
      addTearDown(container.dispose);

      final result = await container
          .read(smsFacadeProvider.notifier)
          .sendReplySms(
            '+111',
            'hello',
            id: 'reply',
            contactName: 'Alice',
            threadId: 'thread-alice',
          );

      expect(result, isTrue);
    },
  );
}

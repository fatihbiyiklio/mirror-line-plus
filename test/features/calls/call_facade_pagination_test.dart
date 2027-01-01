import 'dart:io';

import 'package:mirrorline/core/network/message_protocol.dart';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:mirrorline/core/data/database.dart';
import 'package:mirrorline/core/data/models/call_event.dart';
import 'package:mirrorline/core/services/notification_service.dart';
import 'package:mirrorline/features/calls/call_facade.dart';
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
      'mirrorline_call_facade_test',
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
        callFacadeProvider.overrideWith((ref) {
          return CallFacade(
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

  CallEvent makeEvent({required String id, required DateTime timestamp}) {
    return CallEvent(
      id: id,
      direction: 'incoming',
      number: '+15555550100',
      contactName: 'Test',
      timestamp: timestamp,
      encrypted: '',
      status: 'missed',
      createdAt: timestamp,
    );
  }

  test(
    'Clear call history propagates only a confirmed snapshot from source',
    () async {
      final sent = <MapEntry<String, Map<String, dynamic>>>[];
      final f = buildContainer(
        source: true,
        sent: sent,
      ).read(callFacadeProvider.notifier);
      await f.load();
      final now = DateTime.now();
      await f.add(makeEvent(id: 'old', timestamp: now));
      await f.add(
        makeEvent(id: 'live', timestamp: now).copyWith(status: 'ringing'),
      );
      final snapshot = f.clearableIds;
      expect(snapshot, {'old'});
      await f.add(makeEvent(id: 'later', timestamp: now));
      await f.clearHistory(snapshot);
      expect(sent.single.key, MessageTypes.callDelete);
      expect(sent.single.value, {
        'ids': ['old'],
      });
      expect(f.state.map((e) => e.id), unorderedEquals(['live', 'later']));
      final m = MirrorMessage(
        id: 'm',
        timestamp: 1,
        type: MessageTypes.callDelete,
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
      ).read(callFacadeProvider.notifier);
      await receiver.load();
      await receiver.add(makeEvent(id: 'old', timestamp: now));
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

  test('voice may be offered only for the current ringing SIM call', () async {
    const channel = MethodChannel('io.github.yildizib.mirrorline/telephony');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final requests = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (request) async {
      requests.add(request);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final facade = buildContainer(
      source: true,
    ).read(callFacadeProvider.notifier);
    await facade.load();
    final now = DateTime.now();
    const offer = 'MLS1:192.168.1.3:56789:pin:secret';
    expect(await facade.connectVoice('call', offer), false);
    await facade.handleNativeEvent({'state': 'RINGING'}, id: 'call', now: now);
    expect(await facade.connectVoice('stale', offer), false);
    expect(await facade.connectVoice('call', null), false);
    expect(await facade.connectVoice('call', 'invalid'), false);
    expect(await facade.connectVoice('call', offer), true);
    expect(
      await facade.connectVoice(
        'call',
        offer,
        sharedOnly: true,
        controlPeer: '192.168.1.3',
      ),
      true,
    );
    await facade.handleNativeEvent({'state': 'ANSWERED'}, id: 'next', now: now);
    expect(await facade.connectVoice('call', offer), false);
    await facade.handleNativeEvent({'state': 'ENDED'}, id: 'last', now: now);
    expect(await facade.connectVoice('call', offer), false);
    expect(requests.map((request) => request.method), [
      'voiceConnect',
      'voiceConnect',
    ]);
    expect(requests.first.arguments, {
      'id': 'call',
      'offer': offer,
      'sharedOnly': 'false',
    });
    expect(requests.last.arguments, {
      'id': 'call',
      'offer': offer,
      'sharedOnly': 'true',
      'controlPeer': '192.168.1.3',
    });
  });

  test('loadRecent returns newest-first with limit', () async {
    final container = buildContainer();
    final facade = container.read(callFacadeProvider.notifier);

    final base = DateTime(2025, 1, 1, 12);
    for (var i = 0; i < 30; i++) {
      await facade.add(
        makeEvent(
          id: 'c$i',
          timestamp: base.add(Duration(minutes: i)),
        ),
      );
    }

    final recent = await facade.loadRecent(limit: 10);
    expect(recent.length, 10);
    expect(recent.first.id, 'c29');
    expect(recent.last.id, 'c20');
  });

  test('loadRecent filters by since', () async {
    final container = buildContainer();
    final facade = container.read(callFacadeProvider.notifier);

    await facade.add(makeEvent(id: 'old', timestamp: DateTime(2025, 6, 1)));
    await facade.add(
      makeEvent(id: 'yesterday', timestamp: DateTime(2025, 6, 14, 9)),
    );
    await facade.add(
      makeEvent(id: 'today', timestamp: DateTime(2025, 6, 15, 8)),
    );

    final since = DateTime(2025, 6, 14);
    final recent = await facade.loadRecent(limit: 100, since: since);
    expect(recent.length, 2);
    expect(recent.map((e) => e.id).toList(), ['today', 'yesterday']);
  });

  test('loadOlder paginates with offset', () async {
    final container = buildContainer();
    final facade = container.read(callFacadeProvider.notifier);

    final base = DateTime(2025, 1, 1, 12);
    for (var i = 0; i < 50; i++) {
      await facade.add(
        makeEvent(
          id: 'c$i',
          timestamp: base.add(Duration(minutes: i)),
        ),
      );
    }

    final page1 = await facade.loadOlder(limit: 10, offset: 0);
    expect(page1.length, 10);
    expect(page1.first.id, 'c49');

    final page2 = await facade.loadOlder(limit: 10, offset: 10);
    expect(page2.length, 10);
    expect(page2.first.id, 'c39');
  });
}

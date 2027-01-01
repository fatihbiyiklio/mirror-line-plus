import 'package:mirrorline/shared/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/core/data/daos/peer_dao.dart';
import 'package:mirrorline/core/data/models/peer.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/features/connection/connection_status_provider.dart';
import 'package:mirrorline/features/pairing/local_pairing_identity.dart';
import 'package:mirrorline/features/pairing/pairing_controller.dart';
import 'package:mirrorline/features/pairing/pairing_screen.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/pairing/widgets/qr_display.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

class _Controller extends PairingController {
  _Controller(super.ref);
  bool grant = false;
  final requests = <bool>[];

  @override
  Future<bool> prepareNetwork({required bool request}) async {
    requests.add(request);
    return grant;
  }
}

class _Dao extends PeerDao {
  @override
  Future<Peer?> getPeer() async => Peer(
    id: 'id',
    deviceName: 'Galaxy',
    role: 'main',
    ip: '192.168.1.5',
    port: 45678,
    key: 'AQID',
    publicKey: '',
    createdAt: DateTime(2026),
  );
}

void main() {
  testWidgets('permission, listener and current address gate the QR', (
    tester,
  ) async {
    late _Controller controller;
    final status = ConnectionStatusNotifier();
    final container = ProviderContainer(
      overrides: [
        pairingControllerProvider.overrideWith(
          (ref) => controller = _Controller(ref),
        ),
        connectionStatusProvider.overrideWith((ref) => status),
        peerFacadeProvider.overrideWith((ref) => PeerFacade(dao: _Dao())),
        localPairingIdentityProvider.overrideWith(
          (ref, ip) async => LocalPairingIdentity(
            id: 'id',
            deviceName: 'Galaxy',
            role: 'main',
            publicKey: 'key',
            ip: ip,
            port: 45678,
            keyBase64: 'AQID',
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildMirrorLineTheme(Brightness.light),
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PairingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.requests, [true]);
    expect(find.textContaining('Yakındaki cihazlar'), findsOneWidget);
    expect(find.byType(QrDisplay), findsNothing);
    controller.grant = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(controller.requests.last, isFalse);
    expect(find.textContaining('Yerel ağ adresi'), findsOneWidget);
    status.setLocalIp('192.168.1.5');
    status.setServer(1234, true);
    await tester.pumpAndSettle();
    expect(find.textContaining('dinlemiyor'), findsOneWidget);
    status.setServer(45678, true);
    await tester.pumpAndSettle();
    expect(
      tester.widget<QrDisplay>(find.byType(QrDisplay)).data,
      contains('|192.168.1.5|'),
    );
    status.setLocalIp(null);
    await tester.pumpAndSettle();
    expect(find.byType(QrDisplay), findsNothing);
    status.setLocalIp('192.168.1.7');
    await tester.pumpAndSettle();
    expect(
      tester.widget<QrDisplay>(find.byType(QrDisplay)).data,
      contains('|192.168.1.7|'),
    );
  });
}

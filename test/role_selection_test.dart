import 'dart:async';

import 'package:flutter/services.dart';
import 'package:mirrorline/core/data/daos/peer_dao.dart';
import 'package:mirrorline/core/data/models/peer.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/setup/setup_screen.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/features/pairing/role_selection_controller.dart';
import 'package:mirrorline/features/pairing/role_selection_screen.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

class _Selection extends RoleSelectionController {
  _Selection(super.ref);
  final gate = Completer<void>();
  final roles = <String>[];

  @override
  Future<void> selectRole(String role) {
    roles.add(role);
    return gate.future;
  }
}

class _EmptyDao extends PeerDao {
  @override
  Future<Peer?> getPeer() async => null;
}

void main() {
  for (final role in ['main', 'source']) {
    testWidgets('selecting $role opens the permissions screen', (tester) async {
      late _Selection controller;
      const channel = MethodChannel('io.github.yildizib.mirrorline/telephony');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'setupStatus') {
          expect(call.arguments['role'], role);
          return <String, bool>{'alerts': false};
        }
        return false;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            roleSelectionControllerProvider.overrideWith(
              (ref) => controller = _Selection(ref),
            ),
            peerFacadeProvider.overrideWith(
              (ref) => PeerFacade(dao: _EmptyDao()),
            ),
          ],
          child: const MaterialApp(
            locale: Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: RoleSelectionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l = AppLocalizations.of(
        tester.element(find.byType(RoleSelectionScreen)),
      );
      final choice = find.text(role == 'main' ? l.roleMain : l.roleSource);
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pump();
      expect(controller.roles, [role]);
      controller.gate.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<SetupScreen>(find.byType(SetupScreen)).role, role);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('role selection disables duplicate taps and shows failures', (
    tester,
  ) async {
    late _Selection controller;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          roleSelectionControllerProvider.overrideWith(
            (ref) => controller = _Selection(ref),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RoleSelectionScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Locate via localized labels so a wording change does not break the test.
    final l = AppLocalizations.of(
      tester.element(find.byType(RoleSelectionScreen)),
    );
    final mainRole = find.text(l.roleMain);
    final sourceRole = find.text(l.roleSource);
    await tester.ensureVisible(mainRole);
    await tester.tap(mainRole);
    await tester.pump();
    await tester.ensureVisible(sourceRole);
    await tester.tap(sourceRole);
    expect(controller.roles, ['main']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    controller.gate.completeError(StateError('test failure'));
    await tester.pumpAndSettle();
    expect(find.text(l.setupError), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

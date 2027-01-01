// Match the Flutter Material API currently used by the app.
// ignore: deprecated_member_use
import 'package:mirrorline/shared/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:mirrorline/shared/widgets/selectable_list_scaffold.dart';

void main() {
  testWidgets(
    'Delete snapshots every selected group and ignores later arrivals',
    (tester) async {
      final saved = <String>['A1', 'A2', 'B1'];
      final removed = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SelectableListScaffold<List<String>>(
            items: const [
              ['A1'],
              ['B1'],
            ],
            itemKey: (group) => group.first.substring(0, 1),
            itemBuilder: (_, group, selecting, selected, toggle) => ListTile(
              title: Text(group.first),
              onTap: selecting ? toggle : null,
            ),
            deletionSnapshot: () => [
              for (final prefix in ['A', 'B'])
                saved.where((it) => it.startsWith(prefix)).toList(),
            ],
            onDeleteSelected: (_, groups) async {
              removed.addAll(groups.expand((g) => g));
            },
            emptyMessage: 'Empty',
            selectModeTooltip: 'Select',
            selectedCountLabel: (n) => '$n',
            deleteTooltip: 'Delete',
            deleteTitle: 'Confirm',
            deleteConfirm: (groups) =>
                'Count ${groups.expand((g) => g).length}',
            deletedMessage: 'Done',
          ),
        ),
      );
      await tester.tap(find.byTooltip('Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A1'));
      await tester.pump();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Count 2'), findsOneWidget);
      await tester.tap(find.text('İptal'));
      await tester.pumpAndSettle();
      expect(removed, isEmpty);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      saved.add('A3');
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(removed, ['A1', 'A2']);
      expect(tester.takeException(), isNull);
    },
  );
}

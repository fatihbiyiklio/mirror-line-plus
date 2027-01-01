import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/features/sms/sms_facade.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/sms/sms_thread_provider.dart';
import 'package:mirrorline/features/sms/sms_thread_screen.dart';
import 'package:mirrorline/features/sms/widgets/sms_thread_tile.dart';
import 'package:mirrorline/shared/widgets/empty_state.dart';
import 'package:mirrorline/shared/widgets/selectable_list_scaffold.dart';

class SmsScreen extends ConsumerWidget {
  const SmsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threadsState = ref.watch(smsThreadsPaginatedProvider);
    final threads = threadsState.items.isEmpty && !threadsState.isLoading
        ? ref.watch(smsThreadsProvider)
        : threadsState.items;
    final source = ref.watch(peerFacadeProvider)?.role == 'source';
    ref.watch(smsFacadeProvider);
    final history = ref.read(smsFacadeProvider.notifier);
    final ids = history.clearableIds;
    final l = AppLocalizations.of(context);

    return SelectableListScaffold(
      items: threads,
      deletionSnapshot: () => ref.read(smsThreadsProvider),
      clearAllLabel: l.notificationsClearAll,
      clearAllSummary: ids.isEmpty
          ? null
          : '${l.historyClearSms(ids.length)}\n\n'
                '${source ? l.historySourceScope : l.historyLocalScope}',
      onClearAll: () => history.clearHistory(ids),
      itemKey: (thread) => thread.address,
      dateHeaderOf: (thread) => thread.lastMessage.timestamp,
      onLoadMore: ref.read(smsThreadsPaginatedProvider.notifier).loadMore,
      isLoadingMore: threadsState.isLoading,
      hasReachedEnd: threadsState.hasReachedEnd,
      itemBuilder: (context, thread, isSelecting, isSelected, onTapSelect) =>
          SmsThreadTile(
            thread: thread,
            isSelecting: isSelecting,
            isSelected: isSelected,
            onTapSelect: onTapSelect,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SmsThreadScreen(address: thread.address),
              ),
            ),
          ),
      emptyMessage: l.smsEmpty,
      emptyBuilder: (context) =>
          EmptyState(icon: Icons.message_rounded, message: l.smsEmpty),
      selectModeTooltip: l.smsSelectMode,
      selectedCountLabel: (count) => l.smsSelectedCount(count),
      deleteTooltip: l.commonDeleteSelected,
      deleteTitle: l.smsDeleteSelected,
      deleteConfirm: (selected) => l.smsDeleteConfirmBody(selected.length),
      deletedMessage: l.smsDeleted,
      onDeleteSelected: (context, selected) async {
        final notifier = ref.read(smsFacadeProvider.notifier);
        await notifier.removeMany(
          selected.expand((thread) => thread.messages).map((m) => m.id),
        );
      },
    );
  }
}

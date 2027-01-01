import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/core/data/models/call_event.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/features/calls/call_group_detail_screen.dart';
import 'package:mirrorline/features/calls/call_group_provider.dart';
import 'package:mirrorline/features/calls/call_facade.dart';
import 'package:mirrorline/features/connection/connection_facade.dart';
import 'package:mirrorline/features/connection/live_controls.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/shared/widgets/empty_state.dart';
import 'package:mirrorline/shared/widgets/selectable_list_scaffold.dart';

class CallsScreen extends ConsumerWidget {
  const CallsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsState = ref.watch(callGroupsPaginatedProvider);
    final groups = groupsState.items.isEmpty && !groupsState.isLoading
        ? ref.watch(callGroupsProvider)
        : groupsState.items;
    final source = ref.watch(peerFacadeProvider)?.role == 'source';
    ref.watch(callFacadeProvider);
    final history = ref.read(callFacadeProvider.notifier);
    final ids = history.clearableIds;
    final main = ref.watch(peerFacadeProvider)?.role == 'main';
    final l = AppLocalizations.of(context);

    return SelectableListScaffold(
      items: groups,
      deletionSnapshot: () => ref.read(callGroupsProvider),
      clearAllLabel: l.notificationsClearAll,
      clearAllSummary: ids.isEmpty
          ? null
          : '${l.historyClearCalls(ids.length)}\n\n'
                '${source ? l.historySourceScope : l.historyLocalScope}',
      onClearAll: () => history.clearHistory(ids),
      itemKey: (group) => group.key,
      dateHeaderOf: (group) => group.lastCall.timestamp,
      onLoadMore: ref.read(callGroupsPaginatedProvider.notifier).loadMore,
      isLoadingMore: groupsState.isLoading,
      hasReachedEnd: groupsState.hasReachedEnd,
      itemBuilder: (context, group, isSelecting, isSelected, onTapSelect) =>
          _GroupedCallCard(
            group: group,
            isSelecting: isSelecting,
            isSelected: isSelected,
            onTapSelect: onTapSelect,
            onAnswer: main && group.activeCall != null
                ? () => _answer(context, ref, group.activeCall!)
                : null,
            onReject: () {
              final activeCall = group.activeCall;
              if (activeCall != null) {
                _handleReject(context, ref, activeCall);
              }
            },
            onTap: () {
              if (group.count > 1) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CallGroupDetailScreen(groupKey: group.key),
                  ),
                );
              }
            },
          ),
      emptyMessage: l.callsEmpty,
      emptyBuilder: (context) =>
          EmptyState(icon: Icons.call_end_rounded, message: l.callsEmpty),
      selectModeTooltip: l.callsSelectMode,
      selectedCountLabel: (count) => l.callsSelectedCount(count),
      deleteTooltip: l.commonDeleteSelected,
      deleteTitle: l.callsDeleteSelected,
      deleteConfirm: (selectedGroups) => l.callsDeleteConfirmBody(
        selectedGroups.length,
        _flattenCallIds(selectedGroups).length,
      ),
      deletedMessage: l.callsDeleted,
      onDeleteSelected: (context, selectedGroups) async {
        await ref
            .read(callFacadeProvider.notifier)
            .removeMany(_flattenCallIds(selectedGroups));
      },
    );
  }

  Future<void> _answer(
    BuildContext context,
    WidgetRef ref,
    CallEvent call,
  ) async {
    final l = AppLocalizations.of(context);
    final result = await ref.read(liveControlsProvider).answer(call.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(actionFeedback(l, result, call: true))),
    );
  }

  void _handleReject(BuildContext context, WidgetRef ref, CallEvent call) {
    ref.read(callFacadeProvider.notifier).updateStatus(call.id, 'rejected');

    ref.read(connectionFacadeProvider.notifier).sendCallRejected(call.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).callsRejected)),
    );
  }
}

Set<String> _flattenCallIds(List<CallGroup> groups) {
  final ids = <String>{};
  for (final g in groups) {
    ids.addAll(g.calls.map((c) => c.id));
  }
  return ids;
}

/// One row per caller (grouped). Single-call groups render like a normal
/// call card; multi-call groups show a count badge and open the detail
/// screen on tap.
class _GroupedCallCard extends StatelessWidget {
  final CallGroup group;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback? onTapSelect;
  final VoidCallback onReject;
  final VoidCallback? onAnswer;
  final VoidCallback? onTap;

  const _GroupedCallCard({
    required this.group,
    required this.onReject,
    required this.onAnswer,
    this.isSelecting = false,
    this.isSelected = false,
    this.onTapSelect,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final last = group.lastCall;
    return MobileEntry(
      kind: 1,
      title: group.displayName,
      detail: group.statusLabel(l),
      count: group.count,
      time: _formatTime(last.timestamp),
      detailColor: _statusColor(theme, last.status),
      icon: last.direction == 'incoming'
          ? Icons.call_received_rounded
          : Icons.call_made_rounded,
      onTap: isSelecting
          ? onTapSelect
          : group.count > 1
          ? onTap
          : null,
      selecting: isSelecting,
      selected: isSelected,
      action: !group.hasActive
          ? null
          : Wrap(
              spacing: 12,
              children: [
                if (onAnswer != null)
                  IconButton.filled(
                    tooltip: l.liveAnswer,
                    icon: const Icon(Icons.call_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xff16844a),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: onAnswer,
                  ),
                IconButton.filled(
                  icon: const Icon(Icons.call_end_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: colorScheme.error,
                    foregroundColor: colorScheme.onError,
                  ),
                  onPressed: onReject,
                ),
              ],
            ),
    );
  }

  Color _statusColor(ThemeData theme, String status) {
    final statusColors = theme.status;
    return switch (status) {
      'answered' => statusColors.success,
      'missed' => statusColors.warning,
      'rejected' => theme.colorScheme.error,
      'ringing' => statusColors.success,
      _ => theme.colorScheme.onSurfaceVariant,
    };
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final sameDay =
        time.year == now.year && time.month == now.month && time.day == now.day;
    if (sameDay) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    }
    return '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')} '
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

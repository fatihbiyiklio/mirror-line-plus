import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/features/notifications/notification_facade.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/notifications/notification_group_detail_screen.dart';
import 'package:mirrorline/features/notifications/notification_group_provider.dart';
import 'package:mirrorline/shared/widgets/empty_state.dart';
import 'package:mirrorline/shared/widgets/selectable_list_scaffold.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsState = ref.watch(notificationGroupsPaginatedProvider);
    final groups = groupsState.items.isEmpty && !groupsState.isLoading
        ? ref.watch(notificationGroupsProvider)
        : groupsState.items;
    final source = ref.watch(peerFacadeProvider)?.role == 'source';
    final l = AppLocalizations.of(context);

    return SelectableListScaffold(
      items: groups,
      deletionSnapshot: () => ref.read(notificationGroupsProvider),
      clearAllLabel: l.notificationsClearAll,
      itemKey: (group) => group.key,
      dateHeaderOf: (group) => group.lastEvent.timestamp,
      onLoadMore: ref
          .read(notificationGroupsPaginatedProvider.notifier)
          .loadMore,
      isLoadingMore: groupsState.isLoading,
      hasReachedEnd: groupsState.hasReachedEnd,
      itemBuilder: (context, group, isSelecting, isSelected, onTapSelect) =>
          _GroupedNotificationCard(
            group: group,
            isSelecting: isSelecting,
            isSelected: isSelected,
            onTapSelect: onTapSelect,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    NotificationGroupDetailScreen(packageName: group.key),
              ),
            ),
          ),
      emptyMessage: l.notificationsEmpty,
      emptyBuilder: (context) => EmptyState(
        icon: Icons.notifications_none_rounded,
        message: l.notificationsEmpty,
      ),
      selectModeTooltip: l.notificationsSelectMode,
      selectedCountLabel: (count) => l.notificationsSelectedCount(count),
      deleteTooltip: l.commonDeleteSelected,
      deleteTitle: l.notificationsDeleteSelected,
      deleteConfirm: (selectedGroups) =>
          '${l.notificationsDeleteConfirmBody(_flattenEventIds(selectedGroups).length)}\n\n'
          '${source ? l.notificationsSourceScope : l.notificationsLocalScope}',
      deletedMessage: l.notificationsDeleted,
      onDeleteSelected: (context, selectedGroups) async {
        await ref
            .read(notificationFacadeProvider.notifier)
            .removeMany(_flattenEventIds(selectedGroups));
      },
    );
  }
}

Set<String> _flattenEventIds(List<NotificationGroup> groups) {
  final ids = <String>{};
  for (final g in groups) {
    ids.addAll(g.events.map((e) => e.id));
  }
  return ids;
}

/// One row per app (grouped). Multi-notification groups show a count
/// badge, same visual language as _GroupedCallCard.
class _GroupedNotificationCard extends StatelessWidget {
  final NotificationGroup group;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback? onTapSelect;
  final VoidCallback? onTap;

  const _GroupedNotificationCard({
    required this.group,
    this.isSelecting = false,
    this.isSelected = false,
    this.onTapSelect,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final last = group.lastEvent;

    final subtitle = (last.title.isNotEmpty && last.title != last.appName)
        ? '${last.title}: ${last.text}'
        : last.text;

    return MobileEntry(
      kind: 3,
      title: group.appName,
      detail: subtitle,
      time: _formatTime(last.timestamp),
      count: group.count,
      selected: isSelected,
      selecting: isSelecting,
      onTap: isSelecting ? onTapSelect : onTap,
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final sameDay =
        time.year == now.year && time.month == now.month && time.day == now.day;
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    if (sameDay) return '$hh:$mm';
    return '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')} '
        '$hh:$mm';
  }
}

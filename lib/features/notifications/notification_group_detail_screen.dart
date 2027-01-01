import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/features/connection/live_controls.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/notifications/notification_facade.dart';
import 'package:mirrorline/features/notifications/notification_group_provider.dart';
import 'package:mirrorline/shared/widgets/selectable_list_scaffold.dart';

/// Shows every individual notification from one app -- opened by tapping a
/// grouped row on the notifications list. Same "pass only the key,
/// re-derive live, auto-pop on empty" pattern as CallGroupDetailScreen.
class NotificationGroupDetailScreen extends ConsumerWidget {
  final String packageName;

  const NotificationGroupDetailScreen({required this.packageName, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);
    final groups = ref.watch(notificationGroupsProvider);
    final main = ref.watch(peerFacadeProvider)?.role == 'main';
    final notifications = ref.read(notificationFacadeProvider.notifier);

    NotificationGroup? group;
    for (final g in groups) {
      if (g.key == packageName) {
        group = g;
        break;
      }
    }

    // The group can disappear entirely if every notification in it was
    // deleted or dismissed -- pop back to the list instead of rendering
    // an empty screen.
    if (group == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.maybePop(context);
      });
      return const Scaffold(body: SizedBox.shrink());
    }
    final resolvedGroup = group;

    return SelectableListScaffold<NotificationEvent>(
      items: resolvedGroup.events,
      itemKey: (event) => event.id,
      dateHeaderOf: (event) => event.timestamp,
      itemBuilder: (context, event, isSelecting, isSelected, onTapSelect) =>
          _NotificationDetailTile(
            event: event,
            replyToken: main ? notifications.tokenFor(event.id) : null,
            isSelecting: isSelecting,
            isSelected: isSelected,
            onTapSelect: onTapSelect,
          ),
      // Unreachable in practice: a group with zero events doesn't exist in
      // notificationGroupsProvider, so `group` would already be null above.
      emptyMessage: l.notificationsEmpty,
      useAppBarEntryPoint: true,
      nonSelectingTitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(resolvedGroup.appName, style: const TextStyle(fontSize: 17)),
          Text(
            l.notificationsEventCount(resolvedGroup.count),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      selectModeTooltip: l.commonSelect,
      selectedCountLabel: (count) => l.notificationsSelectedCount(count),
      deleteTooltip: l.commonDeleteSelected,
      deleteTitle: l.notificationsDeleteSelected,
      deleteConfirm: (selected) =>
          '${l.notificationsDeleteOne(selected.length)}\n\n'
          '${main ? l.notificationsLocalScope : l.notificationsSourceScope}',
      deletedMessage: l.notificationsDeleted,
      onDeleteSelected: (context, selected) async {
        await ref
            .read(notificationFacadeProvider.notifier)
            .removeMany(selected.map((e) => e.id));
      },
    );
  }
}

class _NotificationDetailTile extends ConsumerWidget {
  final NotificationEvent event;
  final String? replyToken;
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback? onTapSelect;

  const _NotificationDetailTile({
    required this.event,
    required this.replyToken,
    this.isSelecting = false,
    this.isSelected = false,
    this.onTapSelect,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = (event.title.isNotEmpty && event.title != event.appName)
        ? '${event.title}: ${event.text}'
        : event.text;

    return MobileEntry(
      kind: 3,
      title: _formatFullTime(event.timestamp, context),
      detail: subtitle,
      expanded: true,
      selected: isSelected,
      selecting: isSelecting,
      onTap: isSelecting ? onTapSelect : null,
      action: replyToken == null
          ? null
          : TextButton.icon(
              onPressed: () => _reply(context, ref, replyToken!),
              icon: const Icon(Icons.reply_rounded),
              label: Text(AppLocalizations.of(context).liveReply),
            ),
    );
  }

  Future<void> _reply(BuildContext context, WidgetRef ref, String token) async {
    final l = AppLocalizations.of(context);
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => _ReplySheet(event),
    );
    if (text == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(liveControlsProvider)
        .reply(event, token, text);
    if (messenger.mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text(actionFeedback(l, result))),
      );
    }
  }

  String _formatFullTime(DateTime time, BuildContext context) {
    final now = DateTime.now();
    final sameDay =
        time.year == now.year && time.month == now.month && time.day == now.day;
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final l = AppLocalizations.of(context);
    if (sameDay) return '${l.commonToday} $hh:$mm';
    return '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')}.${time.year} $hh:$mm';
  }
}

class _ReplySheet extends StatefulWidget {
  const _ReplySheet(this.event);
  final NotificationEvent event;
  @override
  State<_ReplySheet> createState() => _ReplySheetState();
}

class _ReplySheetState extends State<_ReplySheet> {
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final l = AppLocalizations.of(context);
    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            MobileEntry(
              kind: 3,
              title: event.title.isEmpty ? event.displayName : event.title,
              detail: event.text,
              expanded: true,
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: input,
              builder: (context, value, _) => MobileCompose(
                controller: input,
                hint: l.smsReplyHint,
                limit: 2000,
                tooltip: l.liveSend,
                onSend: value.text.trim().isEmpty
                    ? null
                    : () => Navigator.pop(context, value.text.trim()),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonCancel),
            ),
          ],
        ),
      ),
    );
  }
}

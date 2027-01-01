import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/core/data/models/call_event.dart';
import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

class CallCard extends StatelessWidget {
  final CallEvent event;
  final VoidCallback onReject;

  /// When true the card shows a checkbox overlay and a tap toggles
  /// selection instead of any single-call action.
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback? onTapSelect;

  const CallCard({
    required this.event,
    required this.onReject,
    this.isSelecting = false,
    this.isSelected = false,
    this.onTapSelect,
    super.key,
  });

  bool get _isActive => event.status == 'ringing';

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    return MobileEntry(
      kind: 1,
      title: event.displayName(l),
      detail: event.statusLabel(l),
      time: _formatTime(event.timestamp),
      selected: isSelected,
      selecting: isSelecting,
      onTap: isSelecting ? onTapSelect : null,
      action: !_isActive
          ? null
          : IconButton.filled(
              icon: const Icon(Icons.call_end_rounded),
              style: IconButton.styleFrom(
                backgroundColor: c.error,
                foregroundColor: c.onError,
              ),
              onPressed: onReject,
            ),
    );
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

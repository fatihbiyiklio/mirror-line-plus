import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/features/sms/sms_thread_provider.dart';

class SmsThreadTile extends StatelessWidget {
  final SmsThread thread;
  final VoidCallback onTap;

  /// When true the tile shows a checkbox overlay and a tap toggles
  /// selection instead of opening the thread.
  final bool isSelecting;
  final bool isSelected;
  final VoidCallback? onTapSelect;

  const SmsThreadTile({
    required this.thread,
    required this.onTap,
    this.isSelecting = false,
    this.isSelected = false,
    this.onTapSelect,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final last = thread.lastMessage;
    return MobileEntry(
      kind: 2,
      title: thread.displayName,
      detail: last.body,
      person: true,
      count: thread.messages.length,
      time: _formatTime(last.timestamp),
      pending: last.status == 'pending',
      detailColor: last.status == 'failed'
          ? Theme.of(context).colorScheme.error
          : null,
      icon: last.direction == 'outgoing' ? Icons.reply_rounded : null,
      onTap: isSelecting ? onTapSelect : onTap,
      selecting: isSelecting,
      selected: isSelected,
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

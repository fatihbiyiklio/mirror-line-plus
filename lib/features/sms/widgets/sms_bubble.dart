import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/core/data/models/sms_message.dart';
import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

class SmsBubble extends StatelessWidget {
  final SmsMessage message;

  const SmsBubble({required this.message, super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final isOutgoing = message.direction == 'outgoing';
    final isFailed = message.status == 'failed';

    return MessageBalloon(
      text: message.body,
      outgoing: isOutgoing,
      failed: isFailed,
      meta: isOutgoing
          ? '${_formatTime(message.timestamp)} · ${message.statusLabel(l)}'
          : _formatTime(message.timestamp),
    );
  }

  String _formatTime(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

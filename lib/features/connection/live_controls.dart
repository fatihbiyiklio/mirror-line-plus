import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/telephony/telephony_channel.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:mirrorline/features/connection/connection_facade.dart';
import 'package:mirrorline/features/connection/live_actions.dart';
import 'package:mirrorline/features/notifications/notification_facade.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

final liveControlsProvider = Provider((ref) => LiveControls(ref));

class LiveControls {
  LiveControls(this.ref);
  final Ref ref;

  Future<ActionResult> answer(String callId) async {
    if (!ref.read(connectionFacadeProvider)) return ActionResult.offline;
    if (!(await Permission.microphone.request()).isGranted) {
      return ActionResult.unavailable;
    }
    final started = await TelephonyChannel.invokeAction('voiceAnswer', {
      'id': callId,
    });
    return started ? ActionResult.submitted : ActionResult.unavailable;
  }

  Future<ActionResult> reply(
    NotificationEvent event,
    String token,
    String text,
  ) async {
    final notifications = ref.read(notificationFacadeProvider.notifier);
    if (notifications.tokenFor(event.id) != token) {
      return ActionResult.unavailable;
    }
    final result = await ref
        .read(connectionFacadeProvider.notifier)
        .control(
          LiveAction.reply,
          token,
          packageName: event.packageName,
          text: text.trim(),
        );
    if (result == ActionResult.submitted ||
        result == ActionResult.unavailable) {
      notifications.revoke(token);
    }
    return result;
  }
}

String actionFeedback(
  AppLocalizations l,
  ActionResult result, {
  bool call = false,
}) => switch (result) {
  ActionResult.disabled => l.liveDisabled,
  ActionResult.offline => l.liveOffline,
  ActionResult.unknown => l.liveUnknown,
  ActionResult.unavailable => l.liveFailed,
  ActionResult.submitted => call ? l.liveAnswerSent : l.liveSubmitted,
};

import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/core/data/models/sms_message.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/features/connection/connection_facade.dart';
import 'package:mirrorline/features/sms/sms_thread_provider.dart';
import 'package:mirrorline/features/sms/widgets/sms_bubble.dart';
import 'package:mirrorline/shared/widgets/date_grouped_list.dart';

/// Full conversation with one address: every message exchanged with them,
/// oldest first, chat-bubble style, with the reply composer inline at the
/// bottom -- makes it visually obvious a reply belongs to this thread,
/// unlike the old flat global list + popup dialog.
class SmsThreadScreen extends ConsumerStatefulWidget {
  final String address;

  const SmsThreadScreen({required this.address, super.key});

  @override
  ConsumerState<SmsThreadScreen> createState() => _SmsThreadScreenState();
}

class _SmsThreadScreenState extends ConsumerState<SmsThreadScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToBottom(animate: false),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animate = true}) {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (animate) {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  Future<void> _send(SmsMessage lastMessage) async {
    if (!ref.read(connectionFacadeProvider)) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    await ref
        .read(connectionFacadeProvider.notifier)
        .sendReplySms(
          widget.address,
          text,
          contactName: lastMessage.contactName,
          threadId: lastMessage.threadId,
        );

    if (!mounted) return;
    _controller.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  Widget build(BuildContext context) {
    final connected = ref.watch(smsConnectionStatusProvider);
    final threadState = ref.watch(
      smsThreadDetailPaginatedProvider(widget.address),
    );
    final messages = threadState.items;

    if (messages.isEmpty &&
        threadState.hasLoadedInitial &&
        !threadState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final latest = ref.read(
          smsThreadDetailPaginatedProvider(widget.address),
        );
        if (latest.hasLoadedInitial &&
            !latest.isLoading &&
            latest.items.isEmpty) {
          Navigator.maybePop(context);
        }
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    if (messages.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.address)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final displayName = messages.reversed
        .map((m) => m.contactName)
        .firstWhere((name) => name.isNotEmpty, orElse: () => widget.address);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            PersonBadge(displayName, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollEndNotification &&
                    !threadState.isLoading &&
                    !threadState.hasReachedEnd) {
                  final metrics = notification.metrics;
                  if (metrics.pixels <= metrics.minScrollExtent + 500) {
                    ref
                        .read(
                          smsThreadDetailPaginatedProvider(
                            widget.address,
                          ).notifier,
                        )
                        .loadOlder();
                  }
                }
                return false;
              },
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (threadState.isLoading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                  ...buildDateGroupedItems(
                    context: context,
                    items: messages,
                    timestampOf: (message) => message.timestamp,
                    itemBuilder: (context, message) =>
                        SmsBubble(message: message),
                  ),
                ],
              ),
            ),
          ),
          _ComposeBar(
            controller: _controller,
            onSend: () => _send(messages.last),
            enabled: connected,
          ),
        ],
      ),
    );
  }
}

class _ComposeBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool enabled;

  const _ComposeBar({
    required this.controller,
    required this.onSend,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => MobileCompose(
            controller: controller,
            enabled: enabled,
            hint: enabled ? l.smsReplyHint : l.connStatusDisconnected,
            tooltip: enabled ? l.liveSend : l.connStatusDisconnected,
            onSend: enabled && value.text.trim().isNotEmpty ? onSend : null,
          ),
        ),
      ),
    );
  }
}

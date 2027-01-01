import 'package:mirrorline/shared/mobile_components.dart';
// Keep the same Material API as the rest of the app and older supported SDKs.
// ignore: deprecated_member_use
import 'package:mirrorline/shared/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/pairing/pairing_screen.dart';
import 'package:mirrorline/features/setup/setup_controller.dart';
import 'package:mirrorline/l10n/app_localizations.dart';

class SetupScreen extends ConsumerStatefulWidget {
  final String role;
  const SetupScreen({super.key, required this.role});
  @override
  ConsumerState<SetupScreen> createState() => _SetupState();
}

class _SetupState extends ConsumerState<SetupScreen>
    with WidgetsBindingObserver {
  late final controller = SetupController(widget.role);
  Map<String, bool>? status;
  bool guide = false, busy = false, failed = false;
  int revision = 0;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    final current = ++revision;
    try {
      final audit = await controller.audit();
      if (!mounted || current != revision) return;
      final previouslyReady =
          status?['phone'] == true &&
          status?['sms'] == true &&
          status?['alerts'] == true;
      setState(() {
        status = audit;
        failed = false;
      });
      if (!previouslyReady) await controller.startIfReady(audit);
    } catch (_) {
      if (mounted && revision == current) setState(() => failed = true);
    }
  }

  Future<void> action(String key, {bool external = false}) async {
    if (busy) return;
    setState(() => busy = true);
    var ok = false;
    try {
      ok = await (external ? controller.open(key) : controller.act(key));
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).setupError)),
        );
    }
    setState(() => busy = false);
    await refresh();
  }

  void changePage(bool next) {
    setState(() => guide = next);
    if (scroll.hasClients) scroll.jumpTo(0);
    refresh();
  }

  Future<void> finish() async {
    await refresh();
    if (!mounted || failed || status == null) return;
    if (controller.needsAttention(status!)) {
      changePage(false);
      return;
    }
    if (await controller.finish(status!) && mounted) Navigator.pop(context);
  }

  void later() => Navigator.pop(context);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final source = controller.source;
    final peer = ref.watch(peerFacadeProvider);
    final paired = peer != null && peer.publicKey.isNotEmpty;
    final values = status ?? const <String, bool>{};
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final required = controller.requiredChecks.where(values.containsKey);
    final auditKeys = [
      ...required,
      ...controller.shizuku.where(values.containsKey),
      if (values['miui'] == true) 'miuiConfirmed',
    ];
    final ready = auditKeys.where((key) => values[key] == true).length;
    final labels = {
      'phone': l.setupPhone,
      'sms': l.setupSms,
      'mic': l.setupMic,
      'alerts': l.setupAlerts,
      'lan': l.setupLan,
      'full': l.voiceFullScreen,
      'ring': l.setupRing,
      'camera': l.setupCamera,
      'contacts': l.setupContacts,
      'listener': l.setupListener,
      'battery': l.setupBattery,
      'alarms': l.setupAlarms,
      'installed': l.setupInstalled,
      'running': l.setupRunning,
      'grant': l.setupGrant,
      'boot': l.setupBoot,
    };
    Widget checks(Iterable<String> keys, {bool shizuku = false}) => Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final key in keys.where(values.containsKey))
            ListTile(
              title: Text(
                labels[key]!,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              leading: Icon(
                values[key] == true
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                color: values[key] == true
                    ? const Color(0xff21af56)
                    : colors.outline,
                semanticLabel: values[key] == true
                    ? l.setupReady
                    : l.setupMissing,
              ),
              subtitle: key == 'boot'
                  ? Text(l.setupBootHint)
                  : key == 'full' && values[key] != true
                  ? Text(l.voiceFullScreenHint)
                  : null,
              trailing: values[key] == true
                  ? null
                  : const Icon(Icons.chevron_right),
              onTap: busy || values[key] == true
                  ? null
                  : () {
                      if (shizuku && !guide) {
                        changePage(true);
                        return;
                      }
                      if (key == 'boot' ||
                          (shizuku && values['running'] != true)) {
                        action('shizuku', external: true);
                        return;
                      }
                      action(key);
                    },
            ),
        ],
      ),
    );
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 20),
      child: MobileHeading(text),
    );
    Widget launch(String key, String text) => OutlinedButton.icon(
      onPressed: busy ? null : () => action(key, external: true),
      icon: const Icon(Icons.open_in_new_rounded, size: 17),
      label: Text(text),
    );
    Widget step(
      int number,
      String title,
      String body, [
      List<Widget> actions = const [],
    ]) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: colors.primary,
                    child: Text(
                      '$number',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 4, children: actions),
              ],
            ],
          ),
        ),
      ),
    );
    final shizuku = launch(
      'shizuku',
      values['installed'] == true ? l.setupOpen : l.setupInstall,
    );
    final missing = controller.needsAttention(values);
    final voicePlatform = source && values['voicePlatform'] != false;
    return Scaffold(
      appBar: AppBar(
        title: Text(source ? l.roleSource : l.roleMain),
        actions: [
          IconButton(
            onPressed: busy ? null : refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: l.setupRefresh,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Row(
                children: [
                  for (int step = 0; step < 2; step++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: LinearProgressIndicator(
                          minHeight: 5,
                          borderRadius: BorderRadius.circular(5),
                          value: busy || status == null
                              ? null
                              : (guide || step == 0 ? 1 : 0),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: MobileBadge(
                      guide
                          ? Icons.menu_book_rounded
                          : Icons.fact_check_rounded,
                      size: 46,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    guide
                        ? (voicePlatform ? l.setupWireless : l.setupHeader)
                        : l.setupCheck,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.9,
                      fontSize: 29,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (failed) ...[
                    Text(l.setupError, style: TextStyle(color: colors.error)),
                    OutlinedButton(
                      onPressed: refresh,
                      child: Text(l.setupRefresh),
                    ),
                  ],
                  if (status != null && !guide) ...[
                    Text(
                      l.setupHint,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 16,
                        height: 1.35,
                      ),
                    ),
                    heading('$ready / ${auditKeys.length}   ${l.setupReady}'),
                    checks(required),
                    if (values['miui'] == true) ...[
                      heading(l.setupMiuiTitle),
                      Text(l.setupMiuiHint),
                      launch('miui', l.setupInfo),
                      CheckboxListTile(
                        value: values['miuiConfirmed'] == true,
                        title: Text(l.setupMiuiConfirm),
                        onChanged: busy
                            ? null
                            : (checked) async {
                                await controller.confirmMiui(checked == true);
                                if (mounted) refresh();
                              },
                      ),
                    ],
                    if (source && !voicePlatform) ...[
                      heading(l.liveTitle),
                      Text(l.setupVoiceUnsupported),
                    ],
                    if (voicePlatform) ...[
                      if (values['voiceLegacy'] == true) ...[
                        heading(l.liveTitle),
                        Text(l.setupLegacyAudio),
                      ],
                      heading(l.setupWireless),
                      checks(controller.shizuku, shizuku: true),
                      if (values.containsKey('voiceAudioPermission')) ...[
                        const SizedBox(height: 8),
                        Text(
                          values['voiceAudioPermission'] == true
                              ? l.setupSourceAudioGranted
                              : l.setupSourceAudioDenied,
                          style: TextStyle(
                            color: values['voiceAudioPermission'] == true
                                ? colors.onSurfaceVariant
                                : colors.error,
                          ),
                        ),
                      ],
                      if (values.containsKey('boot')) ...[
                        const SizedBox(height: 8),
                        checks(const ['boot'], shizuku: true),
                      ],
                    ],
                    TextButton(
                      onPressed: busy ? null : () => action('info'),
                      child: Text(l.setupInfo),
                    ),
                  ],
                  if (status != null && guide) ...[
                    if (voicePlatform) ...[
                      checks(controller.shizuku, shizuku: true),
                      const SizedBox(height: 12),
                      step(1, l.setupWifiTitle, l.setupWifi, [shizuku]),
                      step(2, l.setupDebugTitle, l.setupDebug, [
                        launch('about', l.setupAbout),
                        launch('dev', l.setupDev),
                      ]),
                      step(3, l.setupCodeTitle, l.setupCode, [
                        shizuku,
                        launch('dev', l.setupDev),
                      ]),
                      step(4, l.setupStartTitle, l.setupStart, [
                        shizuku,
                        if (values['grant'] != true)
                          FilledButton(
                            onPressed: busy || values['running'] != true
                                ? null
                                : () => action('grant'),
                            child: Text(l.setupAuth),
                          ),
                      ]),
                      if (values['voiceLegacy'] == true &&
                          !values.containsKey('boot'))
                        step(5, l.setupBootManualTitle, l.setupBootManual, [
                          shizuku,
                        ])
                      else
                        step(5, l.setupBootTitle, l.setupBootGuide, [
                          shizuku,
                          launch('dev', l.setupDev),
                        ]),
                    ],
                    step(
                      voicePlatform ? 6 : 1,
                      paired ? l.setupPaired : l.settingsPairDevice,
                      paired
                          ? (source ? l.setupExisting : l.liveAudioInfo)
                          : (source ? l.setupSourcePair : l.setupHandsetPair),
                      [
                        if (!paired)
                          FilledButton.icon(
                            icon: const Icon(Icons.qr_code),
                            label: Text(l.settingsPairDevice),
                            onPressed: busy
                                ? null
                                : () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const PairingScreen(),
                                      ),
                                    );
                                    if (mounted) refresh();
                                  },
                          ),
                      ],
                    ),
                    if (!source) step(2, l.setupControlsTitle, l.setupControls),
                    if (missing)
                      Text(
                        l.setupRemaining,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.error,
                        ),
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  TextButton(
                    onPressed: busy
                        ? null
                        : guide
                        ? () => changePage(false)
                        : later,
                    child: Text(guide ? l.setupBack : l.setupLater),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy || status == null
                          ? null
                          : guide
                          ? (missing ? () => changePage(false) : finish)
                          : () => changePage(true),
                      child: Text(
                        guide
                            ? (missing ? l.setupReviewMissing : l.setupFinish)
                            : l.setupGuide,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

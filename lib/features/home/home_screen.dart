import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/features/setup/setup_controller.dart';
import 'package:mirrorline/features/setup/setup_screen.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/pairing/role_selection_screen.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/services/notification_service.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/features/calls/calls_screen.dart';
import 'package:mirrorline/features/connection/connection_facade.dart';
import 'package:mirrorline/features/connection/widgets/connection_banner.dart';
import 'package:mirrorline/features/home/home_feed_screen.dart';
import 'package:mirrorline/features/notifications/notification_facade.dart';
import 'package:mirrorline/features/notifications/notification_group_detail_screen.dart';
import 'package:mirrorline/features/notifications/notifications_screen.dart';
import 'package:mirrorline/features/settings/settings_screen.dart';
import 'package:mirrorline/features/sms/sms_screen.dart';
import 'package:mirrorline/features/sms/sms_thread_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  final _pages = const [
    HomeFeedScreen(),
    CallsScreen(),
    SmsScreen(),
    NotificationsScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (NotificationRouter.instance.requests.value != null) {
        _consumePendingNavRequest();
        return;
      }
      await ref.read(peerFacadeProvider.notifier).initialized;
      if (!mounted) return;
      final role = ref.read(peerFacadeProvider)?.role;
      if (role != null && !await SetupController(role).shouldShow()) return;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => role == null
              ? const RoleSelectionScreen()
              : SetupScreen(role: role),
        ),
      );
    });
    // A notification tap may arrive at any time, not just during the first
    // frame -- listen for the lifetime of this screen.
    NotificationRouter.instance.requests.addListener(_handleNavRequest);
  }

  @override
  void dispose() {
    NotificationRouter.instance.requests.removeListener(_handleNavRequest);
    super.dispose();
  }

  void _handleNavRequest() {
    final req = NotificationRouter.instance.requests.value;
    if (req == null) return;
    NotificationRouter.instance.consume();

    final payload = req.payload;
    switch (payload.type) {
      case 'call':
        setState(() => _selectedIndex = 1);
        break;
      case 'sms':
        setState(() => _selectedIndex = 2);
        if (payload.address != null && payload.address!.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SmsThreadScreen(address: payload.address!),
              ),
            );
          });
        }
        break;
      case 'mirrored_notification':
        setState(() => _selectedIndex = 3);
        final eventId = payload.id;
        if (eventId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final events = ref.read(notificationFacadeProvider);
            NotificationEvent? match;
            for (final e in events) {
              if (e.id == eventId) {
                match = e;
                break;
              }
            }
            if (match == null) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NotificationGroupDetailScreen(
                  packageName: match!.packageName,
                ),
              ),
            );
          });
        }
        break;
    }
  }

  void _consumePendingNavRequest() {
    // A tap that happened before this screen existed is still sitting in
    // the router; process it now that we have a context to navigate with.
    if (NotificationRouter.instance.requests.value != null) {
      _handleNavRequest();
    }
  }

  /// Localized title for the active tab, shown in the shared AppBar
  /// instead of a generic app title for every tab.
  String _tabTitle(AppLocalizations l, int index) => switch (index) {
    0 => l.navHome,
    1 => l.navCalls,
    2 => l.navSms,
    3 => l.navNotifications,
    4 => l.navSettings,
    _ => l.appTitle,
  };

  @override
  Widget build(BuildContext context) {
    final isConnected = ref.watch(connectionFacadeProvider);
    final theme = Theme.of(context);
    final status = theme.status;
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_tabTitle(l, _selectedIndex)),
            const SizedBox(width: AppSpacing.sm),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isConnected
                    ? status.success
                    : theme.colorScheme.outlineVariant,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          ConnectionBanner(isConnected: isConnected),
          Expanded(
            child: IndexedStack(index: _selectedIndex, children: _pages),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded),
            label: l.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.call_outlined),
            selectedIcon: const Icon(Icons.call_rounded),
            label: l.navCalls,
          ),
          NavigationDestination(
            icon: const Icon(Icons.message_outlined),
            selectedIcon: const Icon(Icons.message_rounded),
            label: l.navSms,
          ),
          NavigationDestination(
            icon: const Icon(Icons.notifications_outlined),
            selectedIcon: const Icon(Icons.notifications_rounded),
            label: l.navNotifications,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: l.navSettings,
          ),
        ],
      ),
    );
  }
}

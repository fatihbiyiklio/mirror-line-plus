import 'package:mirrorline/shared/mobile_surface.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/features/setup/setup_controller.dart';
import 'package:mirrorline/features/setup/setup_screen.dart';
import 'package:mirrorline/features/pairing/peer_facade.dart';
import 'package:mirrorline/features/pairing/role_selection_screen.dart';
import 'package:mirrorline/core/data/models/notification_event.dart';
import 'package:mirrorline/core/services/notification_service.dart';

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

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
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
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (NotificationRouter.instance.requests.value != null) {
        _consumePendingNavRequest();
        return;
      }
      _checkPermissions();
    });
    // A notification tap may arrive at any time, not just during the first
    // frame -- listen for the lifetime of this screen.
    NotificationRouter.instance.requests.addListener(_handleNavRequest);
  }

  bool _checkingPermissions = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _checkPermissions();
      });
    }
  }

  Future<void> _checkPermissions() async {
    if (_checkingPermissions ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _checkingPermissions = true;
    try {
      await ref.read(peerFacadeProvider.notifier).initialized;
      if (!mounted) return;
      final role = ref.read(peerFacadeProvider)?.role;
      if (role != null && !await SetupController(role).shouldShow()) return;
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => role == null
              ? const RoleSelectionScreen()
              : SetupScreen(role: role),
        ),
      );
    } finally {
      _checkingPermissions = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
    final isConnected =
        ref.watch(connectionFacadeProvider) || ref.watch(iphoneOnlineProvider);
    final l = AppLocalizations.of(context);
    return MobileSurface(
      index: _selectedIndex,
      labels: List.generate(_pages.length, (i) => _tabTitle(l, i)),
      connected: isConnected,
      status: Localizations.localeOf(context).languageCode == 'tr'
          ? (isConnected ? 'Bağlı' : 'Çevrimdışı')
          : (isConnected ? 'Connected' : 'Offline'),
      onTab: (i) => setState(() => _selectedIndex = i),
      body: Column(
        children: [
          ConnectionBanner(isConnected: isConnected),
          Expanded(
            child: IndexedStack(index: _selectedIndex, children: _pages),
          ),
        ],
      ),
    );
  }
}

import 'package:mirrorline/shared/mobile_components.dart';
import 'package:mirrorline/shared/mobile_surface.dart';
import 'package:mirrorline/shared/material.dart';
import 'package:mirrorline/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mirrorline/features/setup/setup_screen.dart';
import 'package:mirrorline/core/theme/theme.dart';
import 'package:mirrorline/features/pairing/role_selection_controller.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  bool _selecting = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l.roleTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 26),
          children: [
            const Center(child: PhoneArt()),
            const SizedBox(height: 18),
            Text(
              l.rolePrompt,
              textAlign: TextAlign.center,

              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 30,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l.roleHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _RoleCard(
              title: l.roleMain,
              subtitle: l.roleMainDesc,
              icon: Icons.phone_android_rounded,
              onTap: _selecting ? null : () => _selectRole('main'),
            ),
            const SizedBox(height: AppSpacing.md),
            _RoleCard(
              title: l.roleSource,
              subtitle: l.roleSourceDesc,
              icon: Icons.sim_card_rounded,
              onTap: _selecting ? null : () => _selectRole('source'),
            ),
            if (_selecting) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _selectRole(String role) async {
    if (_selecting) return;
    setState(() => _selecting = true);
    try {
      await ref.read(roleSelectionControllerProvider).selectRole(role);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SetupScreen(role: role)),
      );
    } catch (error, stack) {
      debugPrint('Role selection failed: ${error.runtimeType}');
      debugPrintStack(stackTrace: stack);
      if (!mounted) return;
      setState(() => _selecting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).setupError)),
      );
    }
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              MobileBadge(
                icon,
                size: 44,
                color: icon == Icons.sim_card_rounded
                    ? const Color(0xff24b65c)
                    : const Color(0xff007aff),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

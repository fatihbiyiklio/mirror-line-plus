import 'package:mirrorline/shared/material.dart';

/// Shared spacing scale so paddings/gaps stay consistent across screens.
abstract class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Shared corner-radius scale.
abstract class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double pill = 999;
}

const _seedColor = Color(0xFF007AFF);

/// Success/warning roles Material's ColorScheme doesn't provide out of the
/// box, kept as a proper ThemeExtension so they stay theme-aware (correct
/// in both light and dark mode) instead of scattered hard-coded
/// Colors.green/orange calls throughout the widget tree.
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  const AppStatusColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
  });

  static const light = AppStatusColors(
    success: Color(0xFF2E7D32),
    onSuccess: Colors.white,
    successContainer: Color(0xFFDBF5DC),
    onSuccessContainer: Color(0xFF0B3B0F),
    warning: Color(0xFFB25E00),
    onWarning: Colors.white,
    warningContainer: Color(0xFFFFE7C2),
    onWarningContainer: Color(0xFF4A2800),
  );

  static const dark = AppStatusColors(
    success: Color(0xFF7BDB7F),
    onSuccess: Color(0xFF0B3B0F),
    successContainer: Color(0xFF1E4A22),
    onSuccessContainer: Color(0xFFC8F5C9),
    warning: Color(0xFFFFB868),
    onWarning: Color(0xFF4A2800),
    warningContainer: Color(0xFF5C3600),
    onWarningContainer: Color(0xFFFFDDB0),
  );

  @override
  AppStatusColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
  }) {
    return AppStatusColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
    );
  }

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) {
    if (other is! AppStatusColors) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        t,
      )!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
    );
  }
}

extension AppThemeX on ThemeData {
  AppStatusColors get status =>
      extension<AppStatusColors>() ?? AppStatusColors.light;
}

ThemeData buildMirrorLineTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: brightness,
      ).copyWith(
        surface: isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7),
        surfaceContainerHigh: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        surfaceContainer: isDark
            ? const Color(0xff161618)
            : const Color(0xffededf2),
        surfaceContainerHighest: isDark
            ? const Color(0xff303033)
            : const Color(0xffe7e8ee),
        outlineVariant: isDark
            ? const Color(0xff47474b)
            : const Color(0xffd5d6dc),
        primaryContainer: isDark
            ? const Color(0xff102f53)
            : const Color(0xffdfedff),
        onPrimaryContainer: isDark
            ? const Color(0xffb9d9ff)
            : const Color(0xff004b9f),
        error: isDark ? const Color(0xffff776d) : const Color(0xffc72821),
        primary: isDark ? const Color(0xFF64B4FF) : const Color(0xFF0069DF),
        onPrimary: isDark ? Colors.black : Colors.white,
        onSurface: isDark ? Colors.white : const Color(0xFF121215),
        onSurfaceVariant: isDark
            ? const Color(0xFFB3B3BC)
            : const Color(0xFF64646F),
      );

  final type = ThemeData(brightness: brightness).textTheme;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: colorScheme.surface,
    extensions: [isDark ? AppStatusColors.dark : AppStatusColors.light],
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colorScheme.surface,
      modalBackgroundColor: colorScheme.surface,
      dragHandleColor: colorScheme.outlineVariant,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled) ? null : Colors.white,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.disabled)
            ? null
            : s.contains(WidgetState.selected)
            ? const Color(0xff23b955)
            : isDark
            ? const Color(0xff47474b)
            : const Color(0xffc5c6cc),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: type.titleLarge!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: colorScheme.onSurface,
        letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colorScheme.surfaceContainerHigh,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colorScheme.surfaceContainer,
      elevation: 0,
      height: 68,
      indicatorColor: colorScheme.primaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected
              ? colorScheme.onSurface
              : colorScheme.onSurfaceVariant,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: type.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: type.labelLarge!.copyWith(fontWeight: FontWeight.w600),
        side: BorderSide.none,
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: type.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: colorScheme.onSurfaceVariant,
      horizontalTitleGap: 12,
      minLeadingWidth: 32,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      titleTextStyle: type.bodyLarge!.copyWith(
        color: colorScheme.onSurface,
        fontSize: 16,
        fontWeight: FontWeight.w500,
        letterSpacing: -.2,
      ),
      subtitleTextStyle: type.bodyMedium!.copyWith(
        color: colorScheme.onSurfaceVariant,
        fontSize: 14,
        height: 1.32,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colorScheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
    ),
  );
}

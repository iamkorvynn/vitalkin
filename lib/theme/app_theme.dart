import 'package:flutter/material.dart';

/// Clinical teal palette, typography, and motion tokens derived from the
/// VitalKin Stitch design system ("VitalKin Clinical Teal").
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF006B5F);
  static const Color primarySeed = Colors.teal;
  static const Color primaryDim = Color(0xFF005E53);
  static const Color primaryContainer = Color(0xFF97F3E2);
  static const Color onPrimaryContainer = Color(0xFF005D51);

  static const Color secondary = Color(0xFF4B645F);
  static const Color secondaryContainer = Color(0xFFCDE8E1);
  static const Color onSecondaryContainer = Color(0xFF3E5751);

  static const Color surface = Color(0xFFF9F9F9);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceMetric = Color(0xFFF2F4F4);
  static const Color surfaceContainer = Color(0xFFECEEEF);
  static const Color surfaceContainerHigh = Color(0xFFE6E9E9);
  static const Color border = Color(0xFFDFE3E4);
  static const Color outlineVariant = Color(0xFFAEB3B3);

  static const Color textPrimary = Color(0xFF2F3334);
  static const Color textSecondary = Color(0xFF5B6061);

  // Vital status semantics (always paired with text labels, never color alone).
  static const Color normalFg = Color(0xFF006B5F);
  static const Color normalDot = Color(0xFF00796B);
  static const Color normalBg = Color(0xFFE6F7F3);
  static const Color normalBorder = Color(0xFF97F3E2);

  static const Color watchFg = Color(0xFF9A5200);
  static const Color watchDot = Color(0xFFD97706);
  static const Color watchBg = Color(0xFFFEF3C7);
  static const Color watchBorder = Color(0xFFFCD34D);

  static const Color highFg = Color(0xFFA82024);
  static const Color highDot = Color(0xFFDC2626);
  static const Color highBg = Color(0xFFFEE2E2);
  static const Color highBorder = Color(0xFFFCA5A5);
}

/// Shared motion timings and reduced-motion / test-loop guards.
class AppMotion {
  AppMotion._();

  /// Set to `false` in widget tests before `pumpAndSettle` when testing
  /// screens with loading shimmer so looping animations cannot hang tests.
  static bool enableLoops = true;

  static const Duration micro = Duration(milliseconds: 180);
  static const Duration transition = Duration(milliseconds: 340);
  static const Duration chartDraw = Duration(milliseconds: 420);
  static const Duration staggerStep = Duration(milliseconds: 55);

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration effective(BuildContext context, Duration normal) =>
      reduceMotion(context) ? Duration.zero : normal;

  /// Smooth fade + gentle horizontal/upward slide route transition.
  static Route<T> route<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: transition,
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (reduceMotion(context)) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

/// Material 3 clinical theme for VitalKin.
class AppTheme {
  AppTheme._();

  static TextStyle numeralStyle(
    double size, {
    Color color = AppColors.textPrimary,
    FontWeight weight = FontWeight.w700,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: -0.5,
      height: 1.1,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData light() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primarySeed,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onPrimaryContainer,
      secondary: AppColors.secondary,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onSecondaryContainer,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outlineVariant: AppColors.outlineVariant,
      error: AppColors.highFg,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: AppColors.surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          backgroundColor: AppColors.surfaceMetric,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceMetric,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.surfaceContainer,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

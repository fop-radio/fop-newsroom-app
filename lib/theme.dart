import 'package:flutter/material.dart';


/// Brand palette taken from the station logo.
///
/// Contrast (WCAG): navy on white ≈ 17:1; deep orange text on white ≈ 4.6:1;
/// navy on orange ≈ 6.9:1. Bright orange is used for fills, underlines and
/// highlights, never for small text on white. Navy and orange differ strongly
/// in lightness, so they stay distinct for all types of colour blindness.
class AppColors {
  AppColors._();

  static const orange = Color(0xFFFA7B00); // logo orange: fills & accents
  static const orangeSoft = Color(0xFFFFAB44); // logo highlight
  static const orangeText = Color(0xFFB45300); // orange that is readable as text on white
  static const orangeTint = Color(0xFFFFF3E6); // very light orange backgrounds
  static const navy = Color(0xFF000E5B); // logo navy: text, buttons
  static const navyTint = Color(0xFFEDEFF7); // very light navy backgrounds

  static const background = Color(0xFFF7F8FB); // soft off-white (easier on the eyes than pure white)
  static const surface = Colors.white;
  static const border = Color(0xFFE2E5EE);
  static const textPrimary = Color(0xFF0B1033);
  static const textSecondary = Color(0xFF454B66);
  static const textMuted = Color(0xFF6B7088);
  static const live = Color(0xFFD32F2F);
}

/// Light theme in the FOP logo colours (same as the listener app).
ThemeData buildTheme() {
  const orange = AppColors.orange;
  const navy = AppColors.navy;

  final scheme = ColorScheme.fromSeed(
    seedColor: navy,
    brightness: Brightness.light,
  ).copyWith(
    primary: navy,
    onPrimary: Colors.white,
    secondary: orange,
    onSecondary: navy,
    tertiary: AppColors.orangeText,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
    error: AppColors.live,
  );

  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    textTheme: base.textTheme.apply(bodyColor: AppColors.textPrimary, displayColor: AppColors.textPrimary),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.navy,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: TextStyle(color: AppColors.navy, fontSize: 19, fontWeight: FontWeight.w800),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: navy,
        side: BorderSide(color: navy.withValues(alpha: 0.35)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.orangeText, textStyle: const TextStyle(fontWeight: FontWeight.w700)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: orange.withValues(alpha: 0.22),
      height: 64,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? navy : AppColors.textMuted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: s.contains(WidgetState.selected) ? navy : AppColors.textMuted,
        ),
      ),
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: AppColors.surface, surfaceTintColor: Colors.transparent),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: AppColors.surface, surfaceTintColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: navy,
      contentTextStyle: const TextStyle(color: Colors.white),
      actionTextColor: AppColors.orangeSoft,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: navy, width: 2)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: orange, linearTrackColor: AppColors.orangeTint),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.orangeTint,
      side: const BorderSide(color: AppColors.border),
      labelStyle: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.orangeTint : AppColors.surface),
        foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? navy : AppColors.textSecondary),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
      ),
    ),
  );
}

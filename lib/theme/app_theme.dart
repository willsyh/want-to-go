import 'package:flutter/material.dart';

/// Central color palette for the Want To Go application.
///
/// Design rules:
///  - Light background : pure white  (#FFFFFF)
///  - Dark background  : pure black  (#000000)
///  - Primary button   : Candy Blue  (#5DADEC)
///  - No gradients anywhere
class AppColors {
  AppColors._();

  // ── Brand ─────────────────────────────────────────────────────────────────
  /// Candy Blue – primary / button / focus colour
  static const Color primary = Color(0xFF5DADEC);

  /// Slightly deeper shade used for pressed states (no gradient; single colour)
  static const Color primaryPressed = Color(0xFF3D95D4);

  // ── Backgrounds ───────────────────────────────────────────────────────────
  static const Color backgroundLight = Color(0xFFFFFFFF); // pure white
  static const Color backgroundDark = Color(0xFF000000); // pure black

  // ── Surfaces (cards / input fills) ────────────────────────────────────────
  static const Color surfaceLight = Color(0xFFF8F9FB);
  static const Color surfaceDark = Color(0xFF141414);

  // ── Text ─────────────────────────────────────────────────────────────────
  static const Color textPrimaryLight = Color(0xFF111111);
  static const Color textSecondaryLight = Color(0xFF6B6B6B);
  static const Color textPrimaryDark = Color(0xFFF5F5F5);
  static const Color textSecondaryDark = Color(0xFF9A9A9A);

  // ── Input borders ─────────────────────────────────────────────────────────
  static const Color borderLight = Color(0xFFDDDDDD);
  static const Color borderDark = Color(0xFF3A3A3A);
  static const Color borderFocused = Color(0xFF5DADEC); // Candy Blue

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const Color error = Color(0xFFE53935);
  static const Color success = Color(0xFF2E7D32);
}

class AppTheme {
  AppTheme._();

  // ── Light ─────────────────────────────────────────────────────────────────
  static ThemeData get lightTheme => _build(Brightness.light);

  // ── Dark ──────────────────────────────────────────────────────────────────
  static ThemeData get darkTheme => _build(Brightness.dark);

  // ── Builder ───────────────────────────────────────────────────────────────
  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = isDark
        ? const ColorScheme.dark(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: AppColors.surfaceDark,
            onSurface: AppColors.textPrimaryDark,
            error: AppColors.error,
          )
        : const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: AppColors.surfaceLight,
            onSurface: AppColors.textPrimaryLight,
            error: AppColors.error,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,

      // ── Typography ────────────────────────────────────────────────────────
      textTheme: TextTheme(
        // Page heading (e.g. "Want To Go")
        headlineLarge: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
          color:
              isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        // Section heading (e.g. "Where are you going?")
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          color:
              isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        // Section label
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color:
              isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        // Body / helper text
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
        // Chip / caption text
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
        // Button label
        labelLarge: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
          color: Colors.white,
        ),
      ),

      // ── Input decoration ──────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppColors.borderFocused, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 2),
        ),
        labelStyle: TextStyle(
          fontSize: 14,
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
        hintStyle: TextStyle(
          fontSize: 14,
          color: isDark
              ? AppColors.textSecondaryDark.withAlpha(180)
              : AppColors.textSecondaryLight.withAlpha(180),
        ),
        prefixIconColor:
            isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
        suffixIconColor:
            isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
        floatingLabelBehavior: FloatingLabelBehavior.auto,
      ),

      // ── Elevated button ───────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.primary.withAlpha(120),
          disabledForegroundColor: Colors.white.withAlpha(160),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
          shadowColor: Colors.transparent,
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
      ),

      // ── Segmented button ──────────────────────────────────────────────────
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary;
            }
            return isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),

      // ── Outlined button ───────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ),

      // ── Divider ───────────────────────────────────────────────────────────
      dividerColor: isDark ? AppColors.borderDark : AppColors.borderLight,

      // ── AppBar ────────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor:
            isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(
          color:
              isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color:
              isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
        ),
      ),
    );
  }
}

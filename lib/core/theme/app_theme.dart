import 'package:flutter/material.dart';

/// Design tokens and Material 3 theme matching the reference screenshots.
abstract final class AppColors {
  static const Color background = Color(0xFFFFF9F4);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color warmSurface = Color(0xFFF6EFE7);
  static const Color warmSurfaceAlt = Color(0xFFF0E7DC);
  static const Color selectedTileFill = Color(0xFFF7EFE6);

  static const Color navyPrimary = Color(0xFF071B38);
  static const Color navyChip = Color(0xFF1A3A68);
  static const Color accentBlue = Color(0xFF234B8C);
  static const Color blueTint = Color(0xFFE9F0FF);

  static const Color textPrimary = Color(0xFF14181F);
  static const Color textSecondary = Color(0xFF5A6270);
  static const Color textMuted = Color(0xFF8A919E);

  static const Color border = Color(0xFFDCD5CD);
  static const Color borderLight = Color(0xFFE8E1D9);

  static const Color successBg = Color(0xFFE3F5E9);
  static const Color successText = Color(0xFF137A3D);

  static const Color warningBg = Color(0xFFF5ECE0);
  static const Color warningText = Color(0xFF5A4021);

  static const Color errorBg = Color(0xFFFCEAEA);
  static const Color errorText = Color(0xFFB91C1C);
}

abstract final class AppTheme {
  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navyPrimary,
        primary: AppColors.navyPrimary,
        surface: AppColors.surface,
        error: AppColors.errorText,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderLight),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.navyPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.errorText),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.errorText, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.borderLight,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

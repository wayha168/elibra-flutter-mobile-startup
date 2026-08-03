import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elibra_app/core/theme/app_palette.dart';

class AppTheme {
  static ThemeData fromPalette(AppPalette p) {
    final base = GoogleFonts.outfitTextTheme();
    return ThemeData(
      useMaterial3: true,
      brightness: p.id == AppThemeId.midnight
          ? Brightness.dark
          : Brightness.light,
      scaffoldBackgroundColor: p.surfacePage,
      colorScheme: ColorScheme(
        brightness: p.id == AppThemeId.midnight
            ? Brightness.dark
            : Brightness.light,
        primary: p.brand500,
        onPrimary: Colors.white,
        secondary: p.brand600,
        onSecondary: Colors.white,
        error: const Color(0xFFD64545),
        onError: Colors.white,
        surface: p.surfaceGlassStrong,
        onSurface: p.textPrimary,
      ),
      textTheme: base.copyWith(
        displaySmall: base.displaySmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.03 * 34,
          color: p.brand700,
          fontSize: 34,
        ),
        headlineMedium: base.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: p.textPrimary,
          fontSize: 24,
        ),
        titleLarge: base.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
          fontSize: 20,
        ),
        titleMedium: base.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
          fontSize: 16,
        ),
        bodyLarge: base.bodyLarge?.copyWith(
          color: p.textPrimary,
          fontSize: 15,
        ),
        bodyMedium: base.bodyMedium?.copyWith(
          color: p.textSecondary,
          fontSize: 14,
        ),
        bodySmall: base.bodySmall?.copyWith(
          color: p.textMuted,
          fontSize: 12,
        ),
        labelLarge: base.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.inputBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.borderSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: p.brand400, width: 1.5),
        ),
        labelStyle: TextStyle(color: p.textPrimary, fontSize: 13, fontWeight: FontWeight.w500),
        hintStyle: TextStyle(color: p.textMuted),
      ),
    );
  }
}

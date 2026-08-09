import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:elibra_app/core/theme/app_palette.dart';

/// App typography: clean Latin UI + Khmer-capable fallbacks from Google Fonts.
class AppTypography {
  AppTypography._();

  /// Latin UI font (modern, readable).
  static String get latinFamily => GoogleFonts.plusJakartaSans().fontFamily!;

  /// Khmer + Latin reading font (covers ខ្មែរ glyphs).
  static String get khmerFamily => GoogleFonts.notoSansKhmer().fontFamily!;

  static List<String> get fallbacks => [
        khmerFamily,
        GoogleFonts.battambang().fontFamily!,
        'Noto Sans Khmer',
        'Battambang',
      ];

  static TextStyle _withKhmer(TextStyle style) {
    return style.copyWith(
      fontFamilyFallback: fallbacks,
      height: style.height ?? 1.45,
    );
  }

  static TextTheme textTheme(ColorScheme scheme, AppPalette p) {
    final base = GoogleFonts.plusJakartaSansTextTheme(
      ThemeData(brightness: scheme.brightness).textTheme,
    );

    TextStyle style(
      TextStyle? source, {
      required double size,
      FontWeight weight = FontWeight.w400,
      Color? color,
      double height = 1.45,
      double letterSpacing = 0,
    }) {
      return _withKhmer(
        (source ?? const TextStyle()).copyWith(
          fontFamily: latinFamily,
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: height,
          letterSpacing: letterSpacing,
        ),
      );
    }

    return base.copyWith(
      displaySmall: style(
        base.displaySmall,
        size: 32,
        weight: FontWeight.w700,
        color: p.brand700,
        height: 1.2,
        letterSpacing: -0.6,
      ),
      headlineMedium: style(
        base.headlineMedium,
        size: 24,
        weight: FontWeight.w700,
        color: p.textPrimary,
        height: 1.25,
        letterSpacing: -0.3,
      ),
      titleLarge: style(
        base.titleLarge,
        size: 20,
        weight: FontWeight.w700,
        color: p.textPrimary,
        height: 1.3,
      ),
      titleMedium: style(
        base.titleMedium,
        size: 16,
        weight: FontWeight.w600,
        color: p.textPrimary,
        height: 1.35,
      ),
      titleSmall: style(
        base.titleSmall,
        size: 14,
        weight: FontWeight.w600,
        color: p.textPrimary,
      ),
      bodyLarge: style(
        base.bodyLarge,
        size: 16,
        weight: FontWeight.w400,
        color: p.textPrimary,
        height: 1.55,
      ),
      bodyMedium: style(
        base.bodyMedium,
        size: 14,
        weight: FontWeight.w400,
        color: p.textSecondary,
        height: 1.5,
      ),
      bodySmall: style(
        base.bodySmall,
        size: 12,
        weight: FontWeight.w400,
        color: p.textMuted,
        height: 1.45,
      ),
      labelLarge: style(
        base.labelLarge,
        size: 14,
        weight: FontWeight.w600,
        color: p.textPrimary,
      ),
      labelMedium: style(
        base.labelMedium,
        size: 12,
        weight: FontWeight.w600,
        color: p.textSecondary,
      ),
    );
  }

  /// Reader body — optimized for long Khmer/English reading.
  static TextStyle readerBody({
    required Color color,
    double fontScale = 1,
  }) {
    return GoogleFonts.notoSansKhmer(
      fontSize: 17 * fontScale,
      height: 1.75,
      fontWeight: FontWeight.w400,
      color: color,
      letterSpacing: 0.1,
    ).copyWith(
      fontFamilyFallback: [
        latinFamily,
        GoogleFonts.plusJakartaSans().fontFamily!,
      ],
    );
  }
}

class AppTheme {
  static ThemeData fromPalette(AppPalette p, {bool khmer = false}) {
    final brightness = p.isDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.brand500,
      onPrimary: Colors.white,
      secondary: p.brand600,
      onSecondary: Colors.white,
      error: const Color(0xFFD64545),
      onError: Colors.white,
      surface: p.surfaceGlassStrong,
      onSurface: p.textPrimary,
    );

    final textTheme = AppTypography.textTheme(scheme, p);
    final family =
        khmer ? AppTypography.khmerFamily : AppTypography.latinFamily;

    // When Khmer is active, prefer Khmer glyphs across the whole UI.
    final localizedTheme = khmer
        ? textTheme.apply(
            fontFamily: family,
            bodyColor: p.textPrimary,
            displayColor: p.textPrimary,
          )
        : textTheme;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: p.surfacePage,
      colorScheme: scheme,
      fontFamily: family,
      textTheme: localizedTheme,
      primaryTextTheme: localizedTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: localizedTheme.titleLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.inputBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
        labelStyle: localizedTheme.labelMedium?.copyWith(color: p.textPrimary),
        hintStyle: localizedTheme.bodyMedium?.copyWith(color: p.textMuted),
      ),
    );
  }
}

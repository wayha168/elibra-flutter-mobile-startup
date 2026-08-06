import 'package:flutter/material.dart';

enum AppThemeId { forest, ocean, sunset, midnight }

class AppPalette {
  const AppPalette({
    required this.id,
    required this.label,
    required this.isDark,
    required this.brand50,
    required this.brand100,
    required this.brand200,
    required this.brand400,
    required this.brand500,
    required this.brand600,
    required this.brand700,
    required this.surfacePage,
    required this.surfaceGlass,
    required this.surfaceGlassStrong,
    required this.surfaceGlassNav,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.borderGlass,
    required this.borderSoft,
    required this.glow,
    required this.blobA,
    required this.blobB,
    required this.blobC,
    required this.inputBg,
    required this.dotColors,
  });

  final AppThemeId id;
  final String label;
  final bool isDark;
  final Color brand50;
  final Color brand100;
  final Color brand200;
  final Color brand400;
  final Color brand500;
  final Color brand600;
  final Color brand700;
  final Color surfacePage;
  final Color surfaceGlass;
  final Color surfaceGlassStrong;
  final Color surfaceGlassNav;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color borderGlass;
  final Color borderSoft;
  final Color glow;
  final Color blobA;
  final Color blobB;
  final Color blobC;
  final Color inputBg;
  final List<Color> dotColors;

  // ─── Light ───────────────────────────────────────────────

  static const forest = AppPalette(
    id: AppThemeId.forest,
    label: 'Forest',
    isDark: false,
    brand50: Color(0xFFF0FAF3),
    brand100: Color(0xFFD9F2E1),
    brand200: Color(0xFFB5E4C4),
    brand400: Color(0xFF5DCB78),
    brand500: Color(0xFF2FAD52),
    brand600: Color(0xFF248A41),
    brand700: Color(0xFF1B6B33),
    surfacePage: Color(0xFFEEF8F1),
    surfaceGlass: Color(0x8CFFFFFF),
    surfaceGlassStrong: Color(0xB8FFFFFF),
    surfaceGlassNav: Color(0xC7FFFFFF),
    textPrimary: Color(0xFF14261B),
    textSecondary: Color(0xFF4D6656),
    textMuted: Color(0xFF7A9484),
    borderGlass: Color(0xA6FFFFFF),
    borderSoft: Color(0x24248A41),
    glow: Color(0x472FAD52),
    blobA: Color(0xFF9FE0B4),
    blobB: Color(0xFFC8F0D6),
    blobC: Color(0xFF7AD496),
    inputBg: Color(0x73FFFFFF),
    dotColors: [Color(0xFF5DCB78), Color(0xFF1B6B33)],
  );

  static const ocean = AppPalette(
    id: AppThemeId.ocean,
    label: 'Ocean',
    isDark: false,
    brand50: Color(0xFFEEF7FB),
    brand100: Color(0xFFD4EBF5),
    brand200: Color(0xFFA9D7EA),
    brand400: Color(0xFF4DB0D4),
    brand500: Color(0xFF1F91BC),
    brand600: Color(0xFF177498),
    brand700: Color(0xFF125A76),
    surfacePage: Color(0xFFEAF5FA),
    surfaceGlass: Color(0x8CFFFFFF),
    surfaceGlassStrong: Color(0xB8FFFFFF),
    surfaceGlassNav: Color(0xC7FFFFFF),
    textPrimary: Color(0xFF0F2430),
    textSecondary: Color(0xFF466374),
    textMuted: Color(0xFF6F8A9A),
    borderGlass: Color(0xA6FFFFFF),
    borderSoft: Color(0x24177498),
    glow: Color(0x471F91BC),
    blobA: Color(0xFF8FD0E8),
    blobB: Color(0xFFC5E8F4),
    blobC: Color(0xFF5DB8D8),
    inputBg: Color(0x73FFFFFF),
    dotColors: [Color(0xFF4DB0D4), Color(0xFF125A76)],
  );

  static const sunset = AppPalette(
    id: AppThemeId.sunset,
    label: 'Sunset',
    isDark: false,
    brand50: Color(0xFFFFF6EF),
    brand100: Color(0xFFFFE6D4),
    brand200: Color(0xFFFFC9A3),
    brand400: Color(0xFFF29A5A),
    brand500: Color(0xFFE07A3E),
    brand600: Color(0xFFC45F28),
    brand700: Color(0xFF9E4A1E),
    surfacePage: Color(0xFFFFF4EC),
    surfaceGlass: Color(0x8CFFFFFF),
    surfaceGlassStrong: Color(0xBDFFFFFF),
    surfaceGlassNav: Color(0xCCFFFFFF),
    textPrimary: Color(0xFF2A1A12),
    textSecondary: Color(0xFF6D5244),
    textMuted: Color(0xFF99786A),
    borderGlass: Color(0xA6FFFFFF),
    borderSoft: Color(0x24C45F28),
    glow: Color(0x47E07A3E),
    blobA: Color(0xFFFFC49A),
    blobB: Color(0xFFFFE0CC),
    blobC: Color(0xFFF0A06A),
    inputBg: Color(0x73FFFFFF),
    dotColors: [Color(0xFFF29A5A), Color(0xFF9E4A1E)],
  );

  static const midnight = AppPalette(
    id: AppThemeId.midnight,
    label: 'Midnight',
    isDark: true,
    brand50: Color(0xFF1A2430),
    brand100: Color(0xFF243142),
    brand200: Color(0xFF334860),
    brand400: Color(0xFF5ECF8A),
    brand500: Color(0xFF3DB870),
    brand600: Color(0xFF2F9A5A),
    brand700: Color(0xFF248048),
    surfacePage: Color(0xFF0E141C),
    surfaceGlass: Color(0x9E1E2A38),
    surfaceGlassStrong: Color(0xC7263446),
    surfaceGlassNav: Color(0xD116202C),
    textPrimary: Color(0xFFE8F0EA),
    textSecondary: Color(0xFFA3B5AB),
    textMuted: Color(0xFF7A8F84),
    borderGlass: Color(0x1FFFFFFF),
    borderSoft: Color(0x335ECF8A),
    glow: Color(0x593DB870),
    blobA: Color(0xFF1E4A36),
    blobB: Color(0xFF163040),
    blobC: Color(0xFF2A5C44),
    inputBg: Color(0x14FFFFFF),
    dotColors: [Color(0xFF3DB870), Color(0xFF0E141C)],
  );

  // ─── Dark variants of color themes ───────────────────────

  static const forestDark = AppPalette(
    id: AppThemeId.forest,
    label: 'Forest',
    isDark: true,
    brand50: Color(0xFF15241A),
    brand100: Color(0xFF1C3224),
    brand200: Color(0xFF2A4A34),
    brand400: Color(0xFF5DCB78),
    brand500: Color(0xFF3DB870),
    brand600: Color(0xFF2F9A5A),
    brand700: Color(0xFF248048),
    surfacePage: Color(0xFF0C1410),
    surfaceGlass: Color(0x9918211A),
    surfaceGlassStrong: Color(0xC2222E24),
    surfaceGlassNav: Color(0xD4121C16),
    textPrimary: Color(0xFFE6F2EA),
    textSecondary: Color(0xFFA0B8A8),
    textMuted: Color(0xFF7A9484),
    borderGlass: Color(0x22FFFFFF),
    borderSoft: Color(0x335DCB78),
    glow: Color(0x592FAD52),
    blobA: Color(0xFF1A3D28),
    blobB: Color(0xFF142820),
    blobC: Color(0xFF254F36),
    inputBg: Color(0x14FFFFFF),
    dotColors: [Color(0xFF5DCB78), Color(0xFF0C1410)],
  );

  static const oceanDark = AppPalette(
    id: AppThemeId.ocean,
    label: 'Ocean',
    isDark: true,
    brand50: Color(0xFF121C24),
    brand100: Color(0xFF1A2834),
    brand200: Color(0xFF253848),
    brand400: Color(0xFF4DB0D4),
    brand500: Color(0xFF3AA0C8),
    brand600: Color(0xFF2A88B0),
    brand700: Color(0xFF1F6E90),
    surfacePage: Color(0xFF0A1218),
    surfaceGlass: Color(0x99162028),
    surfaceGlassStrong: Color(0xC21E2C38),
    surfaceGlassNav: Color(0xD4101820),
    textPrimary: Color(0xFFE4F0F6),
    textSecondary: Color(0xFF9BB0BE),
    textMuted: Color(0xFF6F8A9A),
    borderGlass: Color(0x22FFFFFF),
    borderSoft: Color(0x334DB0D4),
    glow: Color(0x591F91BC),
    blobA: Color(0xFF163848),
    blobB: Color(0xFF122430),
    blobC: Color(0xFF1E4A5C),
    inputBg: Color(0x14FFFFFF),
    dotColors: [Color(0xFF4DB0D4), Color(0xFF0A1218)],
  );

  static const sunsetDark = AppPalette(
    id: AppThemeId.sunset,
    label: 'Sunset',
    isDark: true,
    brand50: Color(0xFF241812),
    brand100: Color(0xFF322018),
    brand200: Color(0xFF4A3024),
    brand400: Color(0xFFF29A5A),
    brand500: Color(0xFFE07A3E),
    brand600: Color(0xFFC45F28),
    brand700: Color(0xFF9E4A1E),
    surfacePage: Color(0xFF140E0C),
    surfaceGlass: Color(0x99241C18),
    surfaceGlassStrong: Color(0xC2322824),
    surfaceGlassNav: Color(0xD4181210),
    textPrimary: Color(0xFFF6EDE6),
    textSecondary: Color(0xFFB8A094),
    textMuted: Color(0xFF8A7468),
    borderGlass: Color(0x22FFFFFF),
    borderSoft: Color(0x33F29A5A),
    glow: Color(0x59E07A3E),
    blobA: Color(0xFF4A2C1C),
    blobB: Color(0xFF2C1A12),
    blobC: Color(0xFF5C3824),
    inputBg: Color(0x14FFFFFF),
    dotColors: [Color(0xFFF29A5A), Color(0xFF140E0C)],
  );

  static AppPalette of(AppThemeId id, {bool dark = false}) {
    // Midnight is always dark.
    if (id == AppThemeId.midnight) return midnight;
    if (!dark) {
      switch (id) {
        case AppThemeId.forest:
          return forest;
        case AppThemeId.ocean:
          return ocean;
        case AppThemeId.sunset:
          return sunset;
        case AppThemeId.midnight:
          return midnight;
      }
    }
    switch (id) {
      case AppThemeId.forest:
        return forestDark;
      case AppThemeId.ocean:
        return oceanDark;
      case AppThemeId.sunset:
        return sunsetDark;
      case AppThemeId.midnight:
        return midnight;
    }
  }
}

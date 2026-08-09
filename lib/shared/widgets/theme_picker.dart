import 'package:flutter/material.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/l10n/locale_controller.dart';
import 'package:elibra_app/core/theme/app_palette.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

/// Compact theme switcher — language, color themes + dark mode toggle.
class ThemeModeDropdown extends StatelessWidget {
  const ThemeModeDropdown({super.key});

  static const _swatches = <AppThemeId, List<Color>>{
    AppThemeId.forest: [Color(0xFF5DCB78), Color(0xFF1B6B33)],
    AppThemeId.ocean: [Color(0xFF4DB0D4), Color(0xFF125A76)],
    AppThemeId.sunset: [Color(0xFFF29A5A), Color(0xFF9E4A1E)],
    AppThemeId.midnight: [Color(0xFF3DB870), Color(0xFF0E141C)],
  };

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    final locale = LocaleScope.of(context);
    final p = controller.palette;
    final s = context.s;
    final colors = _swatches[controller.id]!;

    return PopupMenuButton<Object>(
      tooltip: s.themeAndMode,
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: p.surfaceGlassStrong,
      onSelected: (value) {
        if (value is AppThemeId) {
          controller.setTheme(value);
        } else if (value == 'toggle_dark') {
          controller.toggleDarkMode();
        } else if (value == 'lang_en') {
          locale.setLanguage(AppLanguage.en);
        } else if (value == 'lang_km') {
          locale.setLanguage(AppLanguage.km);
        }
      },
      itemBuilder: (context) {
        return [
          PopupMenuItem<Object>(
            enabled: false,
            child: Text(
              s.language,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.textMuted,
              ),
            ),
          ),
          PopupMenuItem<Object>(
            value: 'lang_en',
            child: Row(
              children: [
                Icon(Icons.language_rounded, size: 20, color: p.brand600),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.english,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                if (!locale.isKhmer)
                  Icon(Icons.check_rounded, size: 18, color: p.brand600),
              ],
            ),
          ),
          PopupMenuItem<Object>(
            value: 'lang_km',
            child: Row(
              children: [
                Icon(Icons.translate_rounded, size: 20, color: p.brand600),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.khmer,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                if (locale.isKhmer)
                  Icon(Icons.check_rounded, size: 18, color: p.brand600),
              ],
            ),
          ),
          const PopupMenuDivider(),
          PopupMenuItem<Object>(
            value: 'toggle_dark',
            enabled: controller.id != AppThemeId.midnight,
            child: Row(
              children: [
                Icon(
                  controller.isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  size: 20,
                  color: p.brand600,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.darkMode,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  controller.isDark
                      ? Icons.toggle_on_rounded
                      : Icons.toggle_off_rounded,
                  size: 32,
                  color: controller.isDark ? p.brand500 : p.textMuted,
                ),
              ],
            ),
          ),
          const PopupMenuDivider(),
          ...AppThemeId.values.map((id) {
            final palette = AppPalette.of(id, dark: controller.isDark);
            final active = controller.id == id;
            final swatch = _swatches[id]!;
            return PopupMenuItem<Object>(
              value: id,
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: swatch,
                      ),
                      border: Border.all(
                        color: active ? palette.textPrimary : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      palette.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  if (active)
                    Icon(Icons.check_rounded, size: 18, color: p.brand600),
                ],
              ),
            );
          }),
        ];
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: p.surfaceGlassStrong,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.borderGlass),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.translate_rounded,
              size: 16,
              color: p.brand600,
            ),
            const SizedBox(width: 6),
            Text(
              locale.isKhmer ? 'ខ្មែរ' : 'EN',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded,
                size: 18, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Full-width language switch for profile settings.
class LanguageSwitchTile extends StatelessWidget {
  const LanguageSwitchTile({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = LocaleScope.of(context);
    final p = context.palette;
    final s = context.s;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.translate_rounded, color: p.brand600),
      title: Text(
        s.language,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
      subtitle: Text(
        locale.isKhmer ? s.khmer : s.english,
        style: TextStyle(fontSize: 12, color: p.textMuted),
      ),
      trailing: SegmentedButton<AppLanguage>(
        segments: [
          ButtonSegment(value: AppLanguage.en, label: Text(s.english)),
          ButtonSegment(value: AppLanguage.km, label: Text(s.khmer)),
        ],
        selected: {locale.language},
        onSelectionChanged: (set) {
          if (set.isNotEmpty) locale.setLanguage(set.first);
        },
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          textStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// Full-width dark mode switch for profile settings.
class DarkModeSwitchTile extends StatelessWidget {
  const DarkModeSwitchTile({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    final p = context.palette;
    final s = context.s;
    final locked = controller.id == AppThemeId.midnight;

    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(
        controller.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
        color: p.brand600,
      ),
      title: Text(
        s.darkMode,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
      subtitle: Text(
        locked ? s.midnightAlwaysDark : s.darkModeSubtitle,
        style: TextStyle(fontSize: 12, color: p.textMuted),
      ),
      value: controller.isDark,
      activeTrackColor: p.brand500,
      activeThumbColor: Colors.white,
      onChanged: locked ? null : (value) => controller.setDarkMode(value),
    );
  }
}

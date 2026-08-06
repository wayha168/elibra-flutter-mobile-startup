import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/app_palette.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

/// Compact theme switcher — color themes + dark mode toggle.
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
    final p = controller.palette;
    final colors = _swatches[controller.id]!;

    return PopupMenuButton<Object>(
      tooltip: 'Theme & dark mode',
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: p.surfaceGlassStrong,
      onSelected: (value) {
        if (value is AppThemeId) {
          controller.setTheme(value);
        } else if (value == 'toggle_dark') {
          controller.toggleDarkMode();
        }
      },
      itemBuilder: (context) {
        return [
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
                    'Dark mode',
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
              controller.isDark
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_rounded,
              size: 16,
              color: p.brand600,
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
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                controller.isDark ? '${p.label} · Dark' : p.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: p.textMuted),
          ],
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
    final locked = controller.id == AppThemeId.midnight;

    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      secondary: Icon(
        controller.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
        color: p.brand600,
      ),
      title: Text(
        'Dark mode',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
      subtitle: Text(
        locked ? 'Midnight is always dark' : 'Dim surfaces for night reading',
        style: TextStyle(fontSize: 12, color: p.textMuted),
      ),
      value: controller.isDark,
      activeTrackColor: p.brand500,
      activeThumbColor: Colors.white,
      onChanged: locked
          ? null
          : (value) => controller.setDarkMode(value),
    );
  }
}

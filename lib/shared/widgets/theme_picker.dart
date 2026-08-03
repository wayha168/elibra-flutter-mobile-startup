import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/app_palette.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

/// Compact theme switcher — place outside forms (e.g. top of login).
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

    return PopupMenuButton<AppThemeId>(
      tooltip: 'Switch theme',
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: p.surfaceGlassStrong,
      onSelected: controller.setTheme,
      itemBuilder: (context) {
        return AppThemeId.values.map((id) {
          final palette = AppPalette.of(id);
          final active = controller.id == id;
          final swatch = _swatches[id]!;
          return PopupMenuItem<AppThemeId>(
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
        }).toList();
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
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              p.label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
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

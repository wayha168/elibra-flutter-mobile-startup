import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/app_palette.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

class ThemeQuickPicker extends StatelessWidget {
  const ThemeQuickPicker({super.key});

  static const _options = <(AppThemeId, List<Color>)>[
    (AppThemeId.forest, [Color(0xFF5DCB78), Color(0xFF1B6B33)]),
    (AppThemeId.ocean, [Color(0xFF4DB0D4), Color(0xFF125A76)]),
    (AppThemeId.sunset, [Color(0xFFF29A5A), Color(0xFF9E4A1E)]),
    (AppThemeId.midnight, [Color(0xFF3DB870), Color(0xFF0E141C)]),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = ThemeScope.of(context);
    final p = controller.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.brand500.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.borderSoft),
      ),
      child: Row(
        children: [
          Text(
            'Theme',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.textSecondary,
            ),
          ),
          const Spacer(),
          ..._options.map((option) {
            final (id, colors) = option;
            final active = controller.id == id;
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: GestureDetector(
                onTap: () => controller.setTheme(id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: colors,
                    ),
                    border: Border.all(
                      color: active ? p.textPrimary : Colors.transparent,
                      width: 2,
                    ),
                    boxShadow: [
                      if (active)
                        BoxShadow(
                          color: p.brand500.withValues(alpha: 0.25),
                          blurRadius: 0,
                          spreadRadius: 3,
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

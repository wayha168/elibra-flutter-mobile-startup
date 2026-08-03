import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

enum HomeTab { home, explore, library, profile }

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({
    super.key,
    required this.active,
    required this.onChanged,
  });

  final HomeTab active;
  final ValueChanged<HomeTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = <(HomeTab, IconData, String)>[
      (HomeTab.home, Icons.home_outlined, 'Home'),
      (HomeTab.explore, Icons.explore_outlined, 'Explore'),
      (HomeTab.library, Icons.menu_book_outlined, 'Library'),
      (HomeTab.profile, Icons.person_outline, 'Profile'),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              color: p.surfaceGlassNav,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.borderGlass),
              boxShadow: [
                BoxShadow(
                  color: p.glow.withValues(alpha: 0.18),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: items.map((item) {
                final (tab, icon, label) = item;
                final selected = tab == active;
                return Expanded(
                  child: InkWell(
                    onTap: () => onChanged(tab),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: selected
                            ? p.brand500.withValues(alpha: 0.12)
                            : Colors.transparent,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icon,
                            size: 22,
                            color: selected ? p.brand600 : p.textMuted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                              color: selected ? p.brand600 : p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}

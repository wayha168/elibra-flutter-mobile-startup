import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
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
    final s = context.s;
    final items = <(HomeTab, IconData, String)>[
      (HomeTab.home, Icons.home_outlined, s.navHome),
      (HomeTab.explore, Icons.explore_outlined, s.navExplore),
      (HomeTab.library, Icons.menu_book_outlined, s.navLibrary),
      (HomeTab.profile, Icons.person_outline, s.navProfile),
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
                  child: _NavItem(
                    icon: icon,
                    label: label,
                    selected: selected,
                    onTap: () => onChanged(tab),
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

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scale = _pressed ? 1.18 : (widget.selected ? 1.1 : 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: widget.selected
              ? p.brand500.withValues(alpha: 0.12)
              : Colors.transparent,
        ),
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: widget.selected ? 24 : 22,
                color: widget.selected ? p.brand600 : p.textMuted,
              ),
              const SizedBox(height: 2),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w500,
                  color: widget.selected ? p.brand600 : p.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

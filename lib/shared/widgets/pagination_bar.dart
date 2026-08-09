import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';

/// Compact `< page / last >` controls for paged lists.
class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.lastPage,
    required this.onPrev,
    required this.onNext,
    this.totalItems,
    this.dense = false,
  });

  final int currentPage;
  final int lastPage;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final int? totalItems;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final safeLast = lastPage < 1 ? 1 : lastPage;
    final safeCurrent = currentPage.clamp(1, safeLast);
    final canPrev = onPrev != null && safeCurrent > 1;
    final canNext = onNext != null && safeCurrent < safeLast;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 20,
        vertical: dense ? 8 : 12,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _PageArrow(
            icon: Icons.chevron_left_rounded,
            enabled: canPrev,
            onTap: canPrev ? onPrev : null,
            tooltip: 'Previous',
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: p.surfaceGlass,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.borderGlass),
            ),
            child: Text(
              totalItems == null
                  ? '$safeCurrent / $safeLast'
                  : '$safeCurrent / $safeLast · $totalItems',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _PageArrow(
            icon: Icons.chevron_right_rounded,
            enabled: canNext,
            onTap: canNext ? onNext : null,
            tooltip: 'Next',
          ),
        ],
      ),
    );
  }
}

class _PageArrow extends StatelessWidget {
  const _PageArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: enabled ? p.brand600 : p.surfaceGlass,
              border: Border.all(
                color: enabled ? p.brand600 : p.borderGlass,
              ),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: p.glow.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              color: enabled ? Colors.white : p.textMuted,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}

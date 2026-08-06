import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/glass.dart';

class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({
    super.key,
    required this.book,
    required this.pageIndex,
    required this.onResume,
    this.compact = false,
  });

  final Book book;
  final int pageIndex;
  final VoidCallback onResume;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = book.pages.clamp(1, 999);
    final current = (pageIndex + 1).clamp(1, total);
    final progress = total == 0 ? 0.0 : current / total;
    final tones = [
      [p.brand100, p.brand200],
      [p.brand200, p.brand100],
      [p.brand50, p.brand100],
      [Color.lerp(p.brand400, p.brand50, 0.75)!, p.brand100],
      [Color.lerp(p.brand500, Colors.white, 0.8)!, p.brand200],
    ];
    final tone = tones[book.tone % tones.length];

    return GestureDetector(
      onTap: onResume,
      child: GlassPanel(
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: compact ? 56 : 64,
              height: compact ? 76 : 88,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: tone,
                ),
              ),
              child: Icon(Icons.menu_book_rounded, color: p.brand600, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Continue reading',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: p.brand600,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: p.brand100,
                      color: p.brand500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Page $current of $total',
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [p.brand400, p.brand600],
                ),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

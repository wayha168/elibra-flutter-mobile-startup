import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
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
    final coverW = compact ? 56.0 : 64.0;
    final coverH = compact ? 76.0 : 88.0;

    return GestureDetector(
      onTap: onResume,
      child: GlassPanel(
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            BookCover(
              book: book,
              width: coverW,
              height: coverH,
              borderRadius: BorderRadius.circular(12),
              iconSize: 28,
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

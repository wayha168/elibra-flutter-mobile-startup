import 'package:flutter/material.dart';
import 'package:elibra_app/core/constants/app_spacing.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/author_avatar.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/category_icons.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/mouse_drag_scroll.dart';

class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
    this.categoryMeta = const [],
  });

  final List<String> categories;
  final String selected;
  final ValueChanged<String> onSelected;
  /// Optional API categories (for cover images / slug).
  final List<BookCategory> categoryMeta;

  BookCategory? _metaFor(String name) {
    for (final c in categoryMeta) {
      if (c.name == name) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    return SizedBox(
      height: 96,
      child: ScrollConfiguration(
        behavior: const MouseDragScrollBehavior(),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          itemCount: categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (context, index) {
            final label = categories[index];
            final active = label == selected;
            final meta = _metaFor(label);
            final display = label == 'All' ? s.all : label;
            final icon = categoryIconFor(meta?.slug ?? label);
            final imageUrl = meta?.resolvedImageUrl;

            return GestureDetector(
              onTap: () => onSelected(label),
              child: SizedBox(
                width: 72,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: active
                            ? LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [p.brand400, p.brand600],
                              )
                            : null,
                        color: active ? null : p.surfaceGlassStrong,
                        border: Border.all(
                          color: active ? p.brand500 : p.borderGlass,
                          width: active ? 2.5 : 1,
                        ),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: p.glow,
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: imageUrl != null && imageUrl.isNotEmpty
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Icon(
                                    icon,
                                    color: active ? Colors.white : p.brand600,
                                    size: 26,
                                  ),
                                ),
                                if (active)
                                  Container(
                                    color: p.brand600.withValues(alpha: 0.35),
                                  ),
                              ],
                            )
                          : Icon(
                              icon,
                              color: active ? Colors.white : p.brand600,
                              size: 26,
                            ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      display,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? p.brand700 : p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    this.onTap,
    this.width,
    this.showBuyBadge = true,
  });

  final Book book;
  final VoidCallback? onTap;
  /// When null, uses the classic 140px cover width (popular / top reads).
  final double? width;
  final bool showBuyBadge;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cardWidth = width ?? 140.0;
    final coverHeight = cardWidth * (176 / 140);
    final buys = book.buysCount;
    final comments = book.commentsCount;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: cardWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                BookCover(
                  book: book,
                  width: cardWidth,
                  height: coverHeight,
                  borderRadius: BorderRadius.circular(16),
                ),
                if (showBuyBadge && buys > 0)
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.brand700.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.local_fire_department_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            buys > 99 ? '99+' : '$buys',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (book.onSale)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          context.s.sale,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: p.textMuted,
                height: 1.2,
              ),
            ),
            if (buys > 0 || comments > 0) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  if (buys > 0) ...[
                    Icon(Icons.shopping_bag_outlined,
                        size: 12, color: p.textMuted),
                    const SizedBox(width: 3),
                    Text(
                      '$buys',
                      style: TextStyle(fontSize: 11, color: p.textMuted),
                    ),
                  ],
                  if (buys > 0 && comments > 0) const SizedBox(width: 10),
                  if (comments > 0) ...[
                    Icon(Icons.chat_bubble_outline_rounded,
                        size: 12, color: p.textMuted),
                    const SizedBox(width: 3),
                    Text(
                      '$comments',
                      style: TextStyle(fontSize: 11, color: p.textMuted),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AuthorBanner extends StatelessWidget {
  const AuthorBanner({
    super.key,
    required this.author,
    this.variant = 0,
    this.onTap,
  });

  final Author author;
  final int variant;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gradients = [
      [p.brand700, p.brand500],
      [p.brand500, p.brand400],
      [p.brand700, Color.lerp(p.brand500, const Color(0xFF1A2E22), 0.3)!],
    ];
    final colors = gradients[variant % gradients.length];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 300,
        height: 156,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          boxShadow: [
            BoxShadow(
              color: p.glow,
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -20,
              top: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: AuthorAvatar(
                author: author,
                size: 48,
                borderWidth: 1.5,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  child: Text(
                    context.s.featuredAuthor,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  author.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  author.subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SearchFieldButton extends StatelessWidget {
  const SearchFieldButton({super.key, this.onTap, this.hint});

  final VoidCallback? onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final label = hint ?? context.s.searchHint;
    return GestureDetector(
      onTap: onTap,
      child: GlassPanel(
        borderRadius: BorderRadius.circular(AppRadii.md),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              Icon(Icons.search_rounded, color: p.textMuted, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(color: p.textMuted, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: p.brand600,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
        ],
      ),
    );
  }
}

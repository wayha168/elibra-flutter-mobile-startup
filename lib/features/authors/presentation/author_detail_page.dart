import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/author_avatar.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/promotion_dialog.dart';

/// Minimal author profile: details, achievements list, books as rows.
class AuthorDetailPage extends StatefulWidget {
  const AuthorDetailPage({super.key, required this.authorId});

  final String authorId;

  @override
  State<AuthorDetailPage> createState() => _AuthorDetailPageState();
}

class _AuthorDetailPageState extends State<AuthorDetailPage> {
  final _catalog = CatalogStore.instance;

  @override
  void initState() {
    super.initState();
    _catalog.addListener(_onChanged);
    _catalog.load();
  }

  @override
  void dispose() {
    _catalog.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _openBook(Book book) {
    Navigator.of(context).pushNamed(
      AppRoutes.bookDetail,
      arguments: book.id,
    );
  }

  List<_Achievement> _achievements(Author author, List<Book> books) {
    final count = int.tryParse(author.booksCount) ?? books.length;
    final categories = books.map((b) => b.category).where((c) => c.isNotEmpty).toSet();
    final freeCount = books.where((b) => b.isFree).length;
    final items = <_Achievement>[
      _Achievement(
        icon: Icons.menu_book_outlined,
        title: '$count published titles',
        subtitle: 'In the E-Libra catalog',
      ),
      if (author.status != null && author.status!.isNotEmpty)
        _Achievement(
          icon: Icons.verified_outlined,
          title: 'Status · ${author.status}',
          subtitle: 'Author account',
        ),
      if (categories.isNotEmpty)
        _Achievement(
          icon: Icons.category_outlined,
          title: '${categories.length} categories',
          subtitle: categories.take(3).join(' · '),
        ),
      if (freeCount > 0)
        _Achievement(
          icon: Icons.volunteer_activism_outlined,
          title: '$freeCount free titles',
          subtitle: 'Available without purchase',
        ),
    ];

    final socials = [
      if (author.website != null) 'Website',
      if (author.facebook != null) 'Facebook',
      if (author.instagram != null) 'Instagram',
      if (author.twitter != null) 'Twitter',
      if (author.youtube != null) 'YouTube',
      if (author.telegram != null) 'Telegram',
      if (author.tiktok != null) 'TikTok',
    ];
    if (socials.isNotEmpty) {
      items.add(
        _Achievement(
          icon: Icons.public_outlined,
          title: '${socials.length} public links',
          subtitle: socials.join(' · '),
        ),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final author = _catalog.authorById(widget.authorId);
    final books = _catalog.booksForAuthor(widget.authorId);

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () => _catalog.load(force: true),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          s.author,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_catalog.loading && author == null)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else if (author == null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Text(
                        s.authorNotFound,
                        style: TextStyle(color: p.textMuted),
                      ),
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AuthorAvatar(author: author, size: 72),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  author.name,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                    letterSpacing: -0.3,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${author.booksCount} ${s.books}'
                                  '${author.genre.isNotEmpty ? ' · ${author.genre}' : ''}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: p.brand600,
                                  ),
                                ),
                                if (author.email != null &&
                                    author.email!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    author.email!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (author.bio.trim().isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                        child: Text(
                          author.bio,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                      child: PromotionDealCard(
                        book: CatalogStore.instance.promotionBooks.isNotEmpty
                            ? CatalogStore.instance.promotionBooks.first
                            : (books.isNotEmpty ? books.first : null),
                        onOpened: (result) {
                          final promo =
                              CatalogStore.instance.promotionBooks.isNotEmpty
                                  ? CatalogStore.instance.promotionBooks.first
                                  : (books.isNotEmpty ? books.first : null);
                          if (result == PromotionSheetResult.viewOffer ||
                              result == PromotionSheetResult.subscribe) {
                            if (promo != null) _openBook(promo);
                          }
                        },
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                      child: Text(
                        s.achievements,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  SliverList.separated(
                    itemCount: _achievements(author, books).length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      indent: 56,
                      endIndent: 20,
                      color: p.borderGlass,
                    ),
                    itemBuilder: (context, index) {
                      final item = _achievements(author, books)[index];
                      return _AchievementTile(item: item);
                    },
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                      child: Row(
                        children: [
                          Text(
                            s.titlesSection,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${books.length}',
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (books.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                        child: Text(
                          s.noBooksFromAuthor,
                          style: TextStyle(color: p.textMuted),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                      sliver: SliverList.separated(
                        itemCount: books.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 76,
                          color: p.borderGlass,
                        ),
                        itemBuilder: (context, index) {
                          final book = books[index];
                          return _AuthorBookRow(
                            book: book,
                            onTap: () => _openBook(book),
                          );
                        },
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Achievement {
  const _Achievement({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.item});

  final _Achievement item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Icon(item.icon, size: 22, color: p.brand600),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthorBookRow extends StatelessWidget {
  const _AuthorBookRow({required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              BookCover(
                book: book,
                width: 48,
                height: 64,
                borderRadius: BorderRadius.circular(8),
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${book.category.isNotEmpty ? book.category : 'Book'} · ${book.priceLabel}',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textMuted, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

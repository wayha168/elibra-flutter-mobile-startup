import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/author_avatar.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/glass.dart';

/// Author profile + their books from the catalog.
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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
                    padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(
                            Icons.arrow_back_rounded,
                            color: p.textPrimary,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Author',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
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
                        'Author not found',
                        style: TextStyle(color: p.textMuted),
                      ),
                    ),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: Column(
                        children: [
                          AuthorAvatar(author: author, size: 112),
                          const SizedBox(height: 16),
                          Text(
                            author.name,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${author.booksCount} books',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: p.brand600,
                            ),
                          ),
                          if (author.bio.trim().isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              author.bio,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                          if (author.email != null &&
                              author.email!.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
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
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                      child: Row(
                        children: [
                          Text(
                            'Books',
                            style: TextStyle(
                              fontSize: 16,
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
                          'No books from this author in the catalog yet.',
                          style: TextStyle(color: p.textMuted),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 14,
                          childAspectRatio: 0.55,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final book = books[index];
                            return _AuthorBookCard(
                              book: book,
                              onTap: () => _openBook(book),
                            );
                          },
                          childCount: books.length,
                        ),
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

class _AuthorBookCard extends StatelessWidget {
  const _AuthorBookCard({required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return GestureDetector(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final coverHeight = constraints.maxWidth * 1.25;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(
                book: book,
                width: constraints.maxWidth,
                height: coverHeight,
                borderRadius: BorderRadius.circular(16),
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
                book.priceLabel,
                style: TextStyle(
                  fontSize: 12,
                  color: p.brand600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

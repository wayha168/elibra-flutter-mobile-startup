import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/books_swipe_carousel.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/home_widgets.dart';

class BooksListPage extends StatefulWidget {
  const BooksListPage({super.key, this.showBack = true});

  final bool showBack;

  @override
  State<BooksListPage> createState() => _BooksListPageState();
}

class _BooksListPageState extends State<BooksListPage> {
  String _category = 'All';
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
    final books = _catalog.books;
    final filtered = _catalog.booksForCategory(_category);
    final topSelling = books.take(8).toList();
    final topReads = books.length > 2
        ? [...books.skip(1), ...books.take(1)].take(8).toList()
        : books;

    final body = SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => _catalog.load(force: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    EdgeInsets.fromLTRB(widget.showBack ? 8 : 20, 8, 20, 8),
                child: Row(
                  children: [
                    if (widget.showBack)
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(Icons.arrow_back_rounded,
                            color: p.textPrimary),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explore',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            'Swipe shelves · tap a cover',
                            style:
                                TextStyle(fontSize: 12, color: p.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_catalog.loading && !_catalog.loaded)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child:
                      Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              )
            else if (_catalog.error != null && !_catalog.loaded)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        'Could not load books',
                        style: TextStyle(color: p.textPrimary),
                      ),
                      TextButton(
                        onPressed: () => _catalog.load(force: true),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: CategoryChips(
                  categories: _catalog.categoryNames,
                  selected: _category,
                  onSelected: (c) => setState(() => _category = c),
                ),
              ),
              if (topSelling.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: BooksSwipeCarousel(
                      title: 'Top selling',
                      subtitle: 'From the library catalog',
                      books: topSelling,
                      autoPlay: true,
                      badgeFor: (_, i) => i < 3 ? '#${i + 1}' : null,
                      onBookTap: _openBook,
                    ),
                  ),
                ),
              if (topReads.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: BooksSwipeCarousel(
                      title: 'Top reads',
                      subtitle: 'More titles to explore',
                      books: topReads,
                      badgeFor: (_, i) => i == 0 ? 'Hot' : null,
                      onBookTap: _openBook,
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: BooksSwipeCarousel(
                    title: _category == 'All' ? 'All books' : _category,
                    books: filtered,
                    onBookTap: _openBook,
                  ),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
      ),
    );

    if (!widget.showBack) return body;

    return Scaffold(
      body: AmbientBackground(child: body),
    );
  }
}

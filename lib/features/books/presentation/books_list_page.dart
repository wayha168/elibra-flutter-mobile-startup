import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/api/user_api.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/books_swipe_carousel.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/home_widgets.dart';
import 'package:elibra_app/shared/widgets/pagination_bar.dart';

class BooksListPage extends StatefulWidget {
  const BooksListPage({
    super.key,
    this.showBack = true,
    this.initialCategory = 'All',
  });

  final bool showBack;
  final String initialCategory;

  @override
  State<BooksListPage> createState() => _BooksListPageState();
}

class _BooksListPageState extends State<BooksListPage> {
  static const _pageSize = 10;

  late String _category;
  int _page = 1;
  final _catalog = CatalogStore.instance;
  List<Book> _topSelling = const [];
  bool _loadingTop = false;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory.isEmpty ? 'All' : widget.initialCategory;
    _catalog.addListener(_onChanged);
    _catalog.load();
    _loadTopSelling();
  }

  Future<void> _loadTopSelling() async {
    setState(() => _loadingTop = true);
    try {
      final books = await CatalogFeedApi.instance.searchTopSelling(limit: 10);
      if (!mounted) return;
      setState(() {
        _topSelling = books;
        _loadingTop = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingTop = false);
    }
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

  void _setCategory(String category) {
    setState(() {
      _category = category;
      _page = 1;
    });
  }

  void _goPrev() {
    if (_page <= 1) return;
    setState(() => _page -= 1);
  }

  void _goNext(int lastPage) {
    if (_page >= lastPage) return;
    setState(() => _page += 1);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final books = _catalog.books;
    final filtering = _category != 'All';
    final filtered = _catalog.booksForCategory(_category);
    final byBuys = _catalog.topByBuys(limit: 10);
    final topSelling = byBuys.isNotEmpty
        ? byBuys
        : (_topSelling.isNotEmpty ? _topSelling : books.take(8).toList());
    final topReads = books.length > 2
        ? [...books.skip(1), ...books.take(1)].take(8).toList()
        : books;

    final lastPage =
        filtered.isEmpty ? 1 : ((filtered.length - 1) ~/ _pageSize) + 1;
    final safePage = _page.clamp(1, lastPage);
    if (safePage != _page) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _page != safePage) setState(() => _page = safePage);
      });
    }
    final start = (safePage - 1) * _pageSize;
    final pageBooks = filtered.skip(start).take(_pageSize).toList();

    final body = SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          setState(() => _page = 1);
          await _catalog.load(force: true);
        },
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
                            s.explore,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          Text(
                            books.isEmpty
                                ? s.swipeShelves
                                : '${books.length} ${s.booksInCatalog}',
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
                        s.couldNotLoadBooks,
                        style: TextStyle(color: p.textPrimary),
                      ),
                      TextButton(
                        onPressed: () => _catalog.load(force: true),
                        child: Text(s.retry),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: CategoryChips(
                  categories: _catalog.categoryNames,
                  categoryMeta: _catalog.categories,
                  selected: _category,
                  onSelected: _setCategory,
                ),
              ),
              if (!filtering && _loadingTop && topSelling.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              if (!filtering && topSelling.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: BooksSwipeCarousel(
                      title: s.topSelling,
                      subtitle: s.fromLibraryCatalog,
                      books: topSelling,
                      autoPlay: true,
                      badgeFor: (_, i) => i < 3 ? '#${i + 1}' : null,
                      onBookTap: _openBook,
                    ),
                  ),
                ),
              if (!filtering && topReads.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: BooksSwipeCarousel(
                      title: s.topReads,
                      subtitle: s.moreTitles,
                      books: topReads,
                      badgeFor: (_, i) => i == 0 ? s.hot : null,
                      onBookTap: _openBook,
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _category == 'All' ? s.allBooks : _category,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '${filtered.length} ${s.titles}',
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                    child: Text(
                      s.noBooksInCategory,
                      style: TextStyle(color: p.textMuted),
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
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
                        final book = pageBooks[index];
                        return _BookGridCard(
                          book: book,
                          onTap: () => _openBook(book),
                        );
                      },
                      childCount: pageBooks.length,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: PaginationBar(
                    currentPage: safePage,
                    lastPage: lastPage,
                    totalItems: filtered.length,
                    onPrev: safePage > 1 ? _goPrev : null,
                    onNext:
                        safePage < lastPage ? () => _goNext(lastPage) : null,
                  ),
                ),
              ],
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

class _BookGridCard extends StatelessWidget {
  const _BookGridCard({required this.book, required this.onTap});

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
                book.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: p.textMuted,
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

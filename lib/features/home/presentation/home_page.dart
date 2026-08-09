import 'dart:async';

import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/catalog/home_feed_store.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/books_swipe_carousel.dart';
import 'package:elibra_app/shared/widgets/continue_reading_card.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/home_widgets.dart';
import 'package:elibra_app/shared/widgets/mouse_drag_scroll.dart';
import 'package:elibra_app/shared/widgets/promotion_dialog.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _category = 'All';
  final _library = LibraryStore.instance;
  final _catalog = CatalogStore.instance;
  final _feeds = HomeFeedStore.instance;
  bool _promoShown = false;

  @override
  void initState() {
    super.initState();
    _library.addListener(_onChanged);
    _catalog.addListener(_onChanged);
    _feeds.addListener(_onChanged);
    AuthApi.instance.addListener(_onChanged);
    _catalog.load().then((_) => _maybeShowPromotion());
    _feeds.load();
  }

  Future<void> _maybeShowPromotion() async {
    if (!mounted || _promoShown) return;
    final promos = _catalog.promotionBooks;
    if (promos.isEmpty) return;
    _promoShown = true;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final result = await showPromotionSheet(context, book: promos.first);
    if (!mounted || result == null) return;
    await _handlePromo(result, promos.first);
  }

  Future<void> _handlePromo(PromotionSheetResult result, Book? book) async {
    if (result == PromotionSheetResult.viewOffer && book != null) {
      _openBook(book);
      return;
    }
    if (result == PromotionSheetResult.subscribe) {
      if (book != null) {
        _openBook(book);
      } else {
        Navigator.of(context).pushNamed(AppRoutes.profileDetail);
      }
    }
  }

  Widget _promotionBanner(Book book) {
    final p = context.palette;
    final s = context.s;
    final off = book.discountPercent != null && book.discountPercent! > 0
        ? '${book.discountPercent!.toStringAsFixed(0)}% ${s.off}'
        : s.specialOffer;
    return GestureDetector(
      onTap: () => _openBook(book),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: p.isDark ? p.surfaceGlassStrong : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.borderGlass),
          boxShadow: [
            BoxShadow(
              color: p.glow.withValues(alpha: 0.18),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.brand100,
              ),
              child: Icon(Icons.local_offer_outlined, color: p.brand700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${s.promotion} · $off',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: p.brand600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  Text(
                    '${s.tapToOpen} · ${book.priceLabel}',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _library.removeListener(_onChanged);
    _catalog.removeListener(_onChanged);
    _feeds.removeListener(_onChanged);
    AuthApi.instance.removeListener(_onChanged);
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

  void _resumeBook(Book book) {
    Navigator.of(context).pushNamed(
      AppRoutes.bookReader,
      arguments: book.id,
    );
  }

  /// Prefer catalog copy so covers / image_id match the rest of the app.
  Book _withCover(Book book) => _catalog.bookById(book.id) ?? book;

  List<Book> _withCovers(List<Book> books) =>
      [for (final b in books) _withCover(b)];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final books = _catalog.books;
    final categories = _catalog.categoryNames;
    final filtering = _category != 'All';
    final categoryPicks = _withCovers(_catalog.booksForCategory(_category));
    // Prefer catalog covers + highest buy counts for top selling.
    final byBuys = _catalog.topByBuys(limit: 10);
    final topSelling = _withCovers(
      byBuys.isNotEmpty
          ? byBuys
          : (_feeds.topSelling.isNotEmpty
              ? _feeds.topSelling
              : books.take(8).toList()),
    );
    final popular = _withCovers(
      _feeds.popular.isNotEmpty
          ? _feeds.popular
          : books.take(10).toList(),
    );
    final recommended = _withCovers(
      _feeds.recommended.isNotEmpty
          ? _feeds.recommended
          : books.take(5).toList(),
    );
    final authors = _catalog.authors;
    final feedsLoading = !filtering && _feeds.loading && !_feeds.loaded;
    final promoBooks = _withCovers(_catalog.promotionBooks.take(8).toList());
    final promoBook = promoBooks.isNotEmpty ? promoBooks.first : null;
    final hasActiveSale = _catalog.onSaleBooks.isNotEmpty;

    Book? continueBook;
    for (final id in _library.recentlyReadIds) {
      final book = _catalog.bookById(id);
      if (book != null && _library.canRead(book.id, book: book)) {
        continueBook = book;
        break;
      }
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _catalog.load(force: true),
            _feeds.load(force: true),
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    const AppLogoMark(size: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.greeting(DateTime.now().hour),
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textSecondary,
                            ),
                          ),
                          Text(
                            s.discoverNext,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context)
                            .pushNamed(AppRoutes.notifications);
                      },
                      child: Container(
                        width: 42,
                        height: 42,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.surfaceGlassStrong,
                          border: Border.all(color: p.borderGlass),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.notifications_outlined,
                          color: p.brand600,
                          size: 20,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        if (AuthApi.instance.isLoggedIn) {
                          Navigator.of(context)
                              .pushNamed(AppRoutes.profileDetail);
                        } else {
                          Navigator.of(context)
                              .pushReplacementNamed(AppRoutes.login);
                        }
                      },
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.surfaceGlassStrong,
                          border: Border.all(color: p.borderGlass),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          AuthApi.instance.currentUser?.initial ?? 'U',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: p.brand600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: SearchFieldButton(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.search),
                ),
              ),
            ),
            if (_catalog.loading && !_catalog.loaded)
              const SoftToBox(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              )
            else if (_catalog.error != null && !_catalog.loaded)
              SoftToBox(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        s.couldNotLoadCatalog,
                        style: TextStyle(color: p.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => _catalog.load(force: true),
                        child: Text(s.retry),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              if (!filtering && continueBook != null)
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: ContinueReadingCard(
                      book: continueBook,
                      pageIndex: _library.pageFor(continueBook.id),
                      onResume: () => _resumeBook(continueBook!),
                    ),
                  ),
                ),
              if (!filtering && promoBook != null) ...[
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: _promotionBanner(promoBook),
                  ),
                ),
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: BooksSwipeCarousel(
                      title: s.promotion,
                      subtitle: hasActiveSale
                          ? s.specialOffer
                          : s.featuredDeals,
                      books: promoBooks,
                      onBookTap: _openBook,
                    ),
                  ),
                ),
              ],
              if (!filtering && authors.isNotEmpty)
                SoftToBox(
                  child: AuthorsForYouCarousel(authors: authors),
                ),
              if (!filtering)
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    child: PromotionDealCard(
                      book: promoBook,
                      onOpened: (result) => _handlePromo(result, promoBook),
                    ),
                  ),
                ),
              SoftToBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    SectionHeader(
                      title: s.exploreCategories,
                      actionLabel: s.seeAll,
                      onAction: () => Navigator.of(context).pushNamed(
                        AppRoutes.books,
                        arguments: _category,
                      ),
                    ),
                    CategoryChips(
                      categories: categories,
                      categoryMeta: _catalog.categories,
                      selected: _category,
                      onSelected: (c) => setState(() => _category = c),
                    ),
                  ],
                ),
              ),
              if (feedsLoading)
                const SoftToBox(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              if (!filtering && topSelling.isNotEmpty)
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: BooksSwipeCarousel(
                      title: s.topSelling,
                      subtitle: s.fromLibraryCatalog,
                      books: topSelling,
                      autoPlay: true,
                      badgeFor: (_, i) => i < 3 ? '#${i + 1}' : null,
                      onBookTap: _openBook,
                      onAction: () => Navigator.of(context).pushNamed(
                        AppRoutes.books,
                        arguments: _category,
                      ),
                    ),
                  ),
                ),
              if (!filtering && recommended.isNotEmpty)
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: BooksSwipeCarousel(
                      title: s.recommended,
                      books: recommended,
                      onBookTap: _openBook,
                    ),
                  ),
                ),
              SoftToBox(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: BooksSwipeCarousel(
                    title: filtering
                        ? '$_category ${s.picks}'
                        : s.popularBooks,
                    books: filtering ? categoryPicks : popular,
                    actionLabel: s.seeAll,
                    onAction: () => Navigator.of(context).pushNamed(
                      AppRoutes.books,
                      arguments: _category,
                    ),
                    onBookTap: _openBook,
                  ),
                ),
              ),
            ],
            const SoftToBox(child: SizedBox(height: 110)),
          ],
        ),
      ),
    );
  }
}

/// Authors carousel with swipe scale + auto-advance.
class AuthorsForYouCarousel extends StatefulWidget {
  const AuthorsForYouCarousel({super.key, required this.authors});

  final List<Author> authors;

  @override
  State<AuthorsForYouCarousel> createState() => _AuthorsForYouCarouselState();
}

class _AuthorsForYouCarouselState extends State<AuthorsForYouCarousel> {
  late final PageController _pageController;
  Timer? _autoTimer;
  int _index = 0;
  bool _userInteracting = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.82);
    _startAutoPlay();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _userInteracting || widget.authors.length < 2) return;
      final next = (_index + 1) % widget.authors.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _onInteractionStart() {
    _userInteracting = true;
    _autoTimer?.cancel();
  }

  void _onInteractionEnd() {
    _userInteracting = false;
    _startAutoPlay();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final authors = widget.authors;
    if (authors.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SectionHeader(
          title: s.authorsForYou,
          actionLabel: s.seeAll,
          onAction: () {
            Navigator.of(context).pushNamed(AppRoutes.authors);
          },
        ),
        SizedBox(
          height: 168,
          child: ScrollConfiguration(
            behavior: const MouseDragScrollBehavior(),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollStartNotification &&
                    notification.dragDetails != null) {
                  _onInteractionStart();
                } else if (notification is ScrollEndNotification) {
                  _onInteractionEnd();
                }
                return false;
              },
              child: PageView.builder(
                controller: _pageController,
                padEnds: false,
                itemCount: authors.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, index) {
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      var scale = 1.0;
                      var opacity = 1.0;
                      if (_pageController.hasClients &&
                          _pageController.position.haveDimensions) {
                        final page = _pageController.page ??
                            _pageController.initialPage.toDouble();
                        final distance = (page - index).abs().clamp(0.0, 1.0);
                        scale = 1.0 - (distance * 0.08);
                        opacity = 1.0 - (distance * 0.25);
                      } else if (index != _index) {
                        scale = 0.94;
                        opacity = 0.85;
                      }

                      return Padding(
                        padding: EdgeInsets.only(
                          left: index == 0 ? 20 : 6,
                          right: 6,
                          top: 4,
                          bottom: 4,
                        ),
                        child: Transform.scale(
                          scale: scale,
                          alignment: Alignment.center,
                          child: Opacity(
                            opacity: opacity,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: AuthorBanner(
                      author: authors[index],
                      variant: index,
                      onTap: () {
                        Navigator.of(context).pushNamed(
                          AppRoutes.authorDetail,
                          arguments: authors[index].id,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(authors.length, (i) {
            final on = i == _index;
            return GestureDetector(
              onTap: () {
                _pageController.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: on ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: on ? p.brand600 : p.brand200.withValues(alpha: 0.8),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class SoftToBox extends StatelessWidget {
  const SoftToBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(child: child);
  }
}

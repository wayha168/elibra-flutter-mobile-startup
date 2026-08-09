import 'dart:async';

import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/books_swipe_carousel.dart';
import 'package:elibra_app/shared/widgets/continue_reading_card.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/home_widgets.dart';
import 'package:elibra_app/shared/widgets/mouse_drag_scroll.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _category = 'All';
  final _library = LibraryStore.instance;
  final _catalog = CatalogStore.instance;

  @override
  void initState() {
    super.initState();
    _library.addListener(_onChanged);
    _catalog.addListener(_onChanged);
    AuthApi.instance.addListener(_onChanged);
    _catalog.load();
  }

  @override
  void dispose() {
    _library.removeListener(_onChanged);
    _catalog.removeListener(_onChanged);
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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final books = _catalog.books;
    final categories = _catalog.categoryNames;
    final popular = _catalog.booksForCategory(_category);
    final topSelling = books.take(8).toList();
    final topReads = books.length > 2
        ? [...books.skip(1), ...books.take(1)].take(8).toList()
        : books;
    final editorsPicks = books.take(5).toList();
    final authors = _catalog.authors;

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
        onRefresh: () => _catalog.load(force: true),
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
                            'Good ${_greeting()}',
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textSecondary,
                            ),
                          ),
                          Text(
                            'Discover your next read',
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
                        'Could not load catalog',
                        style: TextStyle(color: p.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => _catalog.load(force: true),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              if (continueBook != null)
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
              if (authors.isNotEmpty)
                SoftToBox(
                  child: AuthorsForYouCarousel(authors: authors),
                ),
              SoftToBox(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    const SectionHeader(title: 'Browse categories'),
                    CategoryChips(
                      categories: categories,
                      selected: _category,
                      onSelected: (c) => setState(() => _category = c),
                    ),
                  ],
                ),
              ),
              if (topSelling.isNotEmpty)
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: BooksSwipeCarousel(
                      title: 'Top selling',
                      subtitle: 'From the library catalog',
                      books: topSelling,
                      autoPlay: true,
                      badgeFor: (_, i) => i < 3 ? '#${i + 1}' : null,
                      onBookTap: _openBook,
                      onAction: () =>
                          Navigator.of(context).pushNamed(AppRoutes.books),
                    ),
                  ),
                ),
              if (topReads.isNotEmpty)
                SoftToBox(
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
              if (editorsPicks.isNotEmpty)
                SoftToBox(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: BooksSwipeCarousel(
                      title: "Editor's picks",
                      subtitle: 'Featured from the API',
                      books: editorsPicks,
                      onBookTap: _openBook,
                    ),
                  ),
                ),
              SoftToBox(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: BooksSwipeCarousel(
                    title: _category == 'All'
                        ? 'Popular books'
                        : '$_category picks',
                    books: popular,
                    actionLabel: 'See all',
                    onAction: () =>
                        Navigator.of(context).pushNamed(AppRoutes.books),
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

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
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
    final authors = widget.authors;
    if (authors.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SectionHeader(
          title: 'Authors for you',
          actionLabel: 'See all',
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

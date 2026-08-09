import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/features/books/presentation/books_list_page.dart';
import 'package:elibra_app/features/home/presentation/home_page.dart';
import 'package:elibra_app/features/profile/presentation/profile_page.dart';
import 'package:elibra_app/shared/widgets/bottom_nav.dart';
import 'package:elibra_app/shared/widgets/books_swipe_carousel.dart';
import 'package:elibra_app/shared/widgets/continue_reading_card.dart';
import 'package:elibra_app/shared/widgets/glass.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  HomeTab _tab = HomeTab.home;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _tab.index,
                children: const [
                  HomePage(),
                  BooksListPage(showBack: false),
                  _LibraryTab(),
                  ProfilePage(),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: BottomNavBar(
                  active: _tab,
                  onChanged: (tab) => setState(() => _tab = tab),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryTab extends StatefulWidget {
  const _LibraryTab();

  @override
  State<_LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<_LibraryTab> {
  final _library = LibraryStore.instance;
  final _catalog = CatalogStore.instance;

  @override
  void initState() {
    super.initState();
    _library.addListener(_refresh);
    _catalog.addListener(_refresh);
    _catalog.load();
    _library.syncFromApi();
  }

  @override
  void dispose() {
    _library.removeListener(_refresh);
    _catalog.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _openBook(Book book) {
    Navigator.of(context).pushNamed(
      AppRoutes.bookDetail,
      arguments: book.id,
    );
  }

  void _resume(Book book) {
    Navigator.of(context).pushNamed(
      AppRoutes.bookReader,
      arguments: book.id,
    );
  }

  Book? _bookFor(String id) {
    for (final book in _library.ownedBooks) {
      if (book.id == id) return book;
    }
    return _catalog.bookById(id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ownedById = <String, Book>{
      for (final book in _library.ownedBooks) book.id: book,
      for (final book in _catalog.books)
        if (_library.owns(book.id) || book.hasFullAccess || book.isFree)
          book.id: book,
    };
    final owned = ownedById.values.toList();
    final continueIds = _library.recentlyReadIds
        .where((id) => _library.canRead(id, book: _bookFor(id)))
        .toList();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _catalog.load(force: true),
            _library.syncFromApi(),
          ]);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
          SoftToBox(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Library',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _library.isSubscribed
                        ? 'Subscription active · all titles unlocked'
                        : 'Books from your purchases and free unlocks',
                    style: TextStyle(fontSize: 14, color: p.textSecondary),
                  ),
                  if (_library.isSyncing)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Syncing purchases…',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    )
                  else if (_library.syncError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Could not sync purchases. Pull to refresh.',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (continueIds.isNotEmpty)
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Column(
                  children: continueIds.take(3).map((id) {
                    final book = _bookFor(id);
                    if (book == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ContinueReadingCard(
                        book: book,
                        pageIndex: _library.pageFor(book.id),
                        onResume: () => _resume(book),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          if (owned.isEmpty)
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                child: GlassPanel(
                  borderRadius: BorderRadius.circular(18),
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    owned.isEmpty
                        ? 'Nothing here yet. Buy a book to see it in your library.'
                        : 'Nothing here yet. Open a book and subscribe or buy to start reading.',
                    style: TextStyle(color: p.textSecondary, height: 1.45),
                  ),
                ),
              ),
            )
          else
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 100),
                child: BooksSwipeCarousel(
                  title: 'Your books',
                  books: owned,
                  onBookTap: _openBook,
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

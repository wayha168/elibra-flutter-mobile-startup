import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/library/playlist_store.dart';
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
  final _playlists = PlaylistStore.instance;

  @override
  void initState() {
    super.initState();
    _library.addListener(_refresh);
    _catalog.addListener(_refresh);
    _playlists.addListener(_refresh);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _catalog.load();
    if (!_playlists.isLoaded) await _playlists.load();
    await _library.syncFromApi();
  }

  @override
  void dispose() {
    _library.removeListener(_refresh);
    _catalog.removeListener(_refresh);
    _playlists.removeListener(_refresh);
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

  Future<void> _createPlaylist() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        final p = context.palette;
        final s = context.s;
        return AlertDialog(
          backgroundColor: p.surfaceGlassStrong,
          title: Text(s.newPlaylist, style: TextStyle(color: p.textPrimary)),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: p.textPrimary),
            decoration: InputDecoration(
              hintText: s.playlistNameHint,
              hintStyle: TextStyle(color: p.textMuted),
            ),
            onSubmitted: (value) => Navigator.pop(context, value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(s.create, style: TextStyle(color: p.brand600)),
            ),
          ],
        );
      },
    );
    if (name == null || name.isEmpty || !mounted) return;
    final playlist = await _playlists.create(name: name);
    if (!mounted) return;
    Navigator.of(context).pushNamed(
      AppRoutes.playlistDetail,
      arguments: playlist.id,
    );
  }

  Book? _bookFor(String id) {
    for (final book in _library.purchasedBooks) {
      if (book.id == id) return book;
    }
    for (final book in _library.ownedBooks) {
      if (book.id == id) return book;
    }
    return _catalog.bookById(id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final purchased = [
      for (final book in _library.purchasedBooks)
        _catalog.bookById(book.id) ?? book,
    ];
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
                      s.myLibrary,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      purchased.isEmpty
                          ? s.booksYouBuy
                          : s.purchasedCount(purchased.length),
                      style: TextStyle(fontSize: 14, color: p.textSecondary),
                    ),
                    if (_library.isSyncing)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.brand600,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.loadingPurchases,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (_library.syncError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          s.couldNotLoadPurchases,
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
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.playlists,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _createPlaylist(),
                      icon: Icon(Icons.add_rounded,
                          size: 18, color: p.brand600),
                      label: Text(
                        s.newPlaylist,
                        style: TextStyle(
                          color: p.brand600,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Column(
                  children: [
                    for (final playlist in _playlists.playlists)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              Navigator.of(context).pushNamed(
                                AppRoutes.playlistDetail,
                                arguments: playlist.id,
                              );
                            },
                            child: GlassPanel(
                              borderRadius: BorderRadius.circular(16),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: p.brand100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      playlist.isLiked
                                          ? Icons.favorite_rounded
                                          : Icons.queue_music_rounded,
                                      color: playlist.isLiked
                                          ? const Color(0xFFE11D48)
                                          : p.brand600,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          playlist.isLiked
                                              ? s.likedBooks
                                              : playlist.name,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          s.booksCountLabel(
                                              playlist.bookCount),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: p.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_library.isSyncing && purchased.isEmpty)
              const SoftToBox(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else if (purchased.isEmpty)
              SoftToBox(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                  child: GlassPanel(
                    borderRadius: BorderRadius.circular(18),
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      s.noPurchasedYet,
                      style: TextStyle(color: p.textSecondary, height: 1.45),
                    ),
                  ),
                ),
              )
            else ...[
              SoftToBox(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Text(
                    s.purchased,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ),
              SoftToBox(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: BooksSwipeCarousel(
                    title: s.yourBooks,
                    books: purchased,
                    onBookTap: _openBook,
                  ),
                ),
              ),
              SoftToBox(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  child: Column(
                    children: [
                      for (final book in purchased)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ContinueReadingCard(
                            book: book,
                            pageIndex: _library.pageFor(book.id),
                            onResume: () => _openBook(book),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

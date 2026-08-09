import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/theme/app_theme.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/api/book_content_service.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/mouse_drag_scroll.dart';

class BookReaderPage extends StatefulWidget {
  const BookReaderPage({
    super.key,
    required this.bookId,
    this.trial = false,
  });

  final String bookId;
  final bool trial;

  @override
  State<BookReaderPage> createState() => _BookReaderPageState();
}

class _BookReaderPageState extends State<BookReaderPage> {
  late final PageController _pageController;
  List<BookPage> _pages = const [];
  Book? _book;
  int _index = 0;
  bool _chromeVisible = true;
  bool _loading = true;
  bool _loadingMore = false;
  String? _loadError;
  double _fontScale = 1.0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadingMore = false;
      _loadError = null;
      _pages = const [];
    });

    await CatalogStore.instance.load();
    final book =
        await CatalogStore.instance.ensureBook(widget.bookId, force: true);
    if (!mounted) return;

    if (book == null) {
      setState(() {
        _book = null;
        _loading = false;
      });
      return;
    }

    setState(() => _book = book);

    final unlocked = LibraryStore.instance.canRead(widget.bookId, book: book);
    final maxPages = unlocked || !widget.trial ? null : book.pages;

    try {
      final pages = await BookContentService.instance.loadPages(
        book,
        maxPages: maxPages,
        trial: widget.trial,
        onProgress: (partial) {
          if (!mounted || partial.isEmpty) return;
          final saved = LibraryStore.instance.pageFor(widget.bookId);
          final idx = saved.clamp(0, partial.length - 1);
          setState(() {
            _pages = partial;
            _index = idx;
            _loading = false;
            _loadingMore = true;
            _loadError = null;
          });
          if (_pageController.hasClients) {
            _pageController.jumpToPage(idx);
          }
        },
      );

      if (!mounted) return;
      final saved = LibraryStore.instance.pageFor(widget.bookId);
      final initial = pages.isEmpty ? 0 : saved.clamp(0, pages.length - 1);
      setState(() {
        _pages = pages;
        _index = initial;
        _loading = false;
        _loadingMore = false;
        _loadError = pages.isEmpty ? 'No readable content found' : null;
      });
      if (_pageController.hasClients) {
        _pageController.jumpToPage(initial);
      }
      LibraryStore.instance.saveProgress(widget.bookId, initial);
    } catch (_) {
      if (!mounted) return;
      final fallback = book.readerPages(maxPages: maxPages);
      setState(() {
        _pages = fallback;
        _loading = false;
        _loadingMore = false;
        _loadError = 'Could not load PDF — showing preview';
      });
    }
  }

  @override
  void dispose() {
    LibraryStore.instance.saveProgress(widget.bookId, _index);
    _pageController.dispose();
    super.dispose();
  }

  void _toggleChrome() => setState(() => _chromeVisible = !_chromeVisible);

  void _onPageChanged(int i) {
    setState(() => _index = i);
    LibraryStore.instance.saveProgress(widget.bookId, i);
  }

  void _goTo(int page) {
    if (page < 0 || page >= _pages.length) return;
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final book = _book;
    final owned = LibraryStore.instance.canRead(widget.bookId, book: book);
    final loggedIn = AuthApi.instance.isLoggedIn;
    final unlocked = owned || (widget.trial && loggedIn);

    if (_loading) {
      return Scaffold(
        body: AmbientBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: p.brand600, strokeWidth: 2),
                const SizedBox(height: 16),
                Text(
                  s.openingBook,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.preparingPdf,
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!loggedIn) {
      return Scaffold(
        body: AmbientBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded,
                        size: 40, color: p.brand600),
                    const SizedBox(height: 12),
                    Text(
                      s.signInToRead,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed(AppRoutes.login);
                      },
                      child: Text(s.goToLogin,
                          style: TextStyle(color: p.brand600)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child:
                          Text(s.goBack, style: TextStyle(color: p.textMuted)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (book == null || !unlocked) {
      return Scaffold(
        body: AmbientBackground(
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded,
                        size: 40, color: p.brand600),
                    const SizedBox(height: 12),
                    Text(
                      book == null ? s.bookNotFound : s.subscribeOrBuy,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child:
                          Text(s.goBack, style: TextStyle(color: p.brand600)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final progress = _pages.isEmpty ? 0.0 : (_index + 1) / _pages.length;

    return Scaffold(
      backgroundColor: p.surfacePage,
      body: ScrollConfiguration(
        behavior: const MouseDragScrollBehavior(),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(p.surfacePage, p.brand50, 0.45)!,
                      p.surfacePage,
                      Color.lerp(p.surfacePage, p.brand100, 0.25)!,
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: PageView.builder(
                controller: _pageController,
                itemCount: math.max(_pages.length, 1),
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  if (_pages.isEmpty) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: p.brand600,
                        strokeWidth: 2,
                      ),
                    );
                  }
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      var rotateY = 0.0;
                      var scale = 1.0;
                      var opacity = 1.0;
                      if (_pageController.hasClients &&
                          _pageController.position.haveDimensions) {
                        final page = _pageController.page ??
                            _pageController.initialPage.toDouble();
                        final delta = (page - index).clamp(-1.0, 1.0);
                        rotateY = delta * 0.22;
                        scale = 1.0 - (delta.abs() * 0.04);
                        opacity = 1.0 - (delta.abs() * 0.2);
                      }

                      final alignment = rotateY > 0
                          ? Alignment.centerLeft
                          : rotateY < 0
                              ? Alignment.centerRight
                              : Alignment.center;

                      return Transform(
                        alignment: alignment,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0012)
                          ..rotateY(rotateY)
                          ..scaleByDouble(scale, scale, 1, 1),
                        child: Opacity(opacity: opacity, child: child),
                      );
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleChrome,
                      child: _ReaderPageCard(
                        page: _pages[index],
                        title: book.title,
                        fontScale: _fontScale,
                        pageNumber: index + 1,
                        totalPages: _pages.length,
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topCenter,
                    child: AnimatedOpacity(
                      opacity: _chromeVisible ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: IgnorePointer(
                        ignoring: !_chromeVisible,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 12, 0),
                          child: GlassPanel(
                            borderRadius: BorderRadius.circular(18),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: p.textPrimary,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        book.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        _loadingMore
                                            ? s.loadingMorePages
                                            : (_loadError ??
                                                (_pages.isEmpty
                                                    ? ''
                                                    : _pages[_index].chapter)),
                                        style: TextStyle(
                                          color: _loadingMore
                                              ? p.brand600
                                              : p.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Smaller text',
                                  onPressed: () {
                                    setState(() {
                                      _fontScale =
                                          math.max(0.85, _fontScale - 0.1);
                                    });
                                  },
                                  icon: Icon(
                                    Icons.text_decrease_rounded,
                                    color: p.textSecondary,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Larger text',
                                  onPressed: () {
                                    setState(() {
                                      _fontScale =
                                          math.min(1.4, _fontScale + 0.1);
                                    });
                                  },
                                  icon: Icon(
                                    Icons.text_increase_rounded,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: AnimatedOpacity(
                      opacity: _chromeVisible ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: IgnorePointer(
                        ignoring: !_chromeVisible,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: GlassPanel(
                            borderRadius: BorderRadius.circular(16),
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                            child: Row(
                              children: [
                                _NavChip(
                                  icon: Icons.chevron_left_rounded,
                                  enabled: _index > 0,
                                  onTap: () => _goTo(_index - 1),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${_index + 1} / ${_pages.length}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(3),
                                        child: LinearProgressIndicator(
                                          value: progress,
                                          minHeight: 3,
                                          backgroundColor: p.brand100,
                                          color: p.brand500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _NavChip(
                                  icon: Icons.chevron_right_rounded,
                                  enabled: _index < _pages.length - 1,
                                  onTap: () => _goTo(_index + 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavChip extends StatelessWidget {
  const _NavChip({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: enabled ? p.brand100 : p.surfaceGlass,
          border: Border.all(color: p.borderGlass),
        ),
        child: Icon(
          icon,
          size: 20,
          color: enabled ? p.brand700 : p.textMuted,
        ),
      ),
    );
  }
}

class _ReaderPageCard extends StatelessWidget {
  const _ReaderPageCard({
    required this.page,
    required this.title,
    required this.fontScale,
    required this.pageNumber,
    required this.totalPages,
  });

  final BookPage page;
  final String title;
  final double fontScale;
  final int pageNumber;
  final int totalPages;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 64, 18, 72),
        child: GlassPanel(
          borderRadius: BorderRadius.circular(22),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                page.chapter,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: p.brand600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final bytes in page.imageBytes) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(
                            bytes,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                            gaplessPlayback: true,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (page.content.trim().isNotEmpty)
                        Text(
                          page.content,
                          style: AppTypography.readerBody(
                            color: p.textPrimary,
                            fontScale: fontScale,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$pageNumber / $totalPages',
                  style: TextStyle(
                    fontSize: 11,
                    color: p.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

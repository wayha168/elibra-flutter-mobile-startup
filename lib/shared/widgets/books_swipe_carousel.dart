import 'dart:async';

import 'package:flutter/material.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/home_widgets.dart';
import 'package:elibra_app/shared/widgets/mouse_drag_scroll.dart';

/// Horizontal book rail — classic popular / top-reads card size (~2 visible).
class BooksSwipeCarousel extends StatefulWidget {
  const BooksSwipeCarousel({
    super.key,
    required this.title,
    required this.books,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.onBookTap,
    this.autoPlay = false,
    this.badgeFor,
  });

  final String title;
  final String? subtitle;
  final List<Book> books;
  final String? actionLabel;
  final VoidCallback? onAction;
  final ValueChanged<Book>? onBookTap;
  final bool autoPlay;
  /// Extra overlay badge (e.g. rank). Buy count is shown on [BookCard] itself.
  final String? Function(Book book, int index)? badgeFor;

  @override
  State<BooksSwipeCarousel> createState() => _BooksSwipeCarouselState();
}

class _BooksSwipeCarouselState extends State<BooksSwipeCarousel> {
  late final PageController _pageController;
  Timer? _autoTimer;
  int _index = 0;
  bool _userInteracting = false;

  /// Classic popular / top-reads viewport (~2 cards).
  static const _viewportFraction = 0.42;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: _viewportFraction);
    if (widget.autoPlay) _startAutoPlay();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || _userInteracting || widget.books.length < 2) return;
      final next = (_index + 1) % widget.books.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 480),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final books = widget.books;
    if (books.isEmpty) return const SizedBox.shrink();

    // Classic rail height: 140×176 cover + title/author/meta.
    const railHeight = 268.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: widget.title,
          actionLabel:
              widget.actionLabel ?? (books.length > 1 ? 'Swipe →' : null),
          onAction: widget.onAction ??
              (books.length > 1
                  ? () {
                      final next = (_index + 1) % books.length;
                      _pageController.animateToPage(
                        next,
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  : null),
        ),
        if (widget.subtitle != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              widget.subtitle!,
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
          ),
        SizedBox(
          height: railHeight,
          child: ScrollConfiguration(
            behavior: const MouseDragScrollBehavior(),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (!widget.autoPlay) return false;
                if (notification is ScrollStartNotification &&
                    notification.dragDetails != null) {
                  _userInteracting = true;
                  _autoTimer?.cancel();
                } else if (notification is ScrollEndNotification) {
                  _userInteracting = false;
                  _startAutoPlay();
                }
                return false;
              },
              child: PageView.builder(
                controller: _pageController,
                padEnds: false,
                itemCount: books.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, index) {
                  final book = books[index];
                  final badge = widget.badgeFor?.call(book, index);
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
                        opacity = 1.0 - (distance * 0.28);
                      } else if (index != _index) {
                        scale = 0.94;
                        opacity = 0.82;
                      }

                      return Padding(
                        padding: EdgeInsets.only(
                          left: index == 0 ? 20 : 6,
                          right: 6,
                          top: 2,
                          bottom: 2,
                        ),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Transform.scale(
                            scale: scale,
                            alignment: Alignment.centerLeft,
                            child: Opacity(opacity: opacity, child: child),
                          ),
                        ),
                      );
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        BookCard(
                          book: book,
                          onTap: widget.onBookTap == null
                              ? null
                              : () => widget.onBookTap!(book),
                        ),
                        if (badge != null && badge.isNotEmpty)
                          Positioned(
                            left: 8,
                            top: 148,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                badge,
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
                  );
                },
              ),
            ),
          ),
        ),
        if (books.length > 1) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(books.length.clamp(0, 8), (i) {
              final on = i == _index.clamp(0, books.length.clamp(0, 8) - 1);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: on ? 16 : 6,
                height: 5,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  color: on ? p.brand600 : p.brand200.withValues(alpha: 0.75),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

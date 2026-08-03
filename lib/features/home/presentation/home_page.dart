import 'dart:async';

import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/mock/mock_data.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/home_widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _category = 'All';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final books = _category == 'All'
        ? MockData.books
        : MockData.books.where((b) => b.category == _category).toList();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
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
                          'E-Libra',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: p.textPrimary,
                          ),
                        ),
                        Text(
                          'Digital Library',
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      await AuthApi.instance.logout();
                      if (!context.mounted) return;
                      Navigator.of(context)
                          .pushReplacementNamed(AppRoutes.login);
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
                        'A',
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
          const SoftToBox(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SearchFieldButton(),
            ),
          ),
          SoftToBox(
            child: SchoolsNearYouCarousel(schools: MockData.schools),
          ),
          SoftToBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                const SectionHeader(title: 'Browse categories'),
                CategoryChips(
                  categories: MockData.categories,
                  selected: _category,
                  onSelected: (c) => setState(() => _category = c),
                ),
              ],
            ),
          ),
          SoftToBox(
            child: Column(
              children: [
                const SizedBox(height: 12),
                SectionHeader(
                  title: 'Popular books',
                  actionLabel: 'See all',
                  onAction: () {},
                ),
                SizedBox(
                  height: 240,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    itemCount: books.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, index) {
                      return BookCard(book: books[index]);
                    },
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Schools carousel with swipe scale + auto-advance.
class SchoolsNearYouCarousel extends StatefulWidget {
  const SchoolsNearYouCarousel({super.key, required this.schools});

  final List<School> schools;

  @override
  State<SchoolsNearYouCarousel> createState() => _SchoolsNearYouCarouselState();
}

class _SchoolsNearYouCarouselState extends State<SchoolsNearYouCarousel> {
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
      if (!mounted || _userInteracting || widget.schools.length < 2) return;
      final next = (_index + 1) % widget.schools.length;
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
    final schools = widget.schools;

    return Column(
      children: [
        SectionHeader(
          title: 'Schools near you',
          actionLabel: 'Swipe →',
          onAction: () {
            if (schools.length < 2) return;
            final next = (_index + 1) % schools.length;
            _pageController.animateToPage(
              next,
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
            );
          },
        ),
        SizedBox(
          height: 168,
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
              itemCount: schools.length,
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
                  child: SchoolBanner(
                    school: schools[index],
                    variant: index,
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(schools.length, (i) {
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

/// Tiny helper so sliver children stay tidy.
class SoftToBox extends StatelessWidget {
  const SoftToBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(child: child);
  }
}

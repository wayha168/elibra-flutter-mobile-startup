import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/features/home/presentation/home_page.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/books_swipe_carousel.dart';
import 'package:elibra_app/shared/widgets/continue_reading_card.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/theme_picker.dart';

/// Profile tab — summary of the signed-in user + library shortcuts.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _library = LibraryStore.instance;
  final _catalog = CatalogStore.instance;
  final _auth = AuthApi.instance;
  bool _loadingProfile = false;

  @override
  void initState() {
    super.initState();
    _library.addListener(_refresh);
    _auth.addListener(_refresh);
    _catalog.addListener(_refresh);
    _catalog.load();
    _bootstrap();
  }

  @override
  void dispose() {
    _library.removeListener(_refresh);
    _auth.removeListener(_refresh);
    _catalog.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _bootstrap() async {
    if (!_auth.isLoggedIn) return;
    if (_auth.currentUser != null) return;
    await _refreshFromApi(silent: true);
  }

  Future<void> _refreshFromApi({bool silent = false}) async {
    if (!_auth.isLoggedIn) {
      if (!silent && mounted) {
        AppToast.info(context, 'Sign in to view your profile');
      }
      return;
    }
    setState(() => _loadingProfile = true);
    if (!silent) AppToast.loading(context, 'Loading profile…');
    try {
      final user = await _auth.me();
      if (!mounted) return;
      if (!silent) {
        if (user != null) {
          AppToast.success(context, 'Profile updated');
        } else {
          AppToast.error(context, 'Could not load profile');
        }
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (!silent) AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      if (!silent) AppToast.error(context, 'Something went wrong');
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  void _openDetails() {
    if (!_auth.isLoggedIn) {
      AppToast.info(context, 'Sign in to view profile details');
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      return;
    }
    Navigator.of(context).pushNamed(AppRoutes.profileDetail);
  }

  void _resume(Book book) {
    Navigator.of(context).pushNamed(
      AppRoutes.bookReader,
      arguments: book.id,
    );
  }

  void _openBook(Book book) {
    Navigator.of(context).pushNamed(
      AppRoutes.bookDetail,
      arguments: book.id,
    );
  }

  Future<void> _logout() async {
    AppToast.loading(context, 'Signing out…');
    try {
      await _auth.logout();
      if (!mounted) return;
      AppToast.success(context, 'Signed out');
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, 'Could not sign out cleanly');
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final user = _auth.currentUser;
    final ownedById = <String, Book>{
      for (final book in _library.ownedBooks) book.id: book,
      for (final book in _catalog.books)
        if (_library.owns(book.id) || book.hasFullAccess || book.isFree)
          book.id: book,
    };
    final ownedOnly = ownedById.values.toList();
    final readBooks = <Book>[];
    for (final id in _library.recentlyReadIds) {
      final book = _catalog.bookById(id) ?? ownedById[id];
      if (book != null &&
          _library.canRead(book.id, book: book) &&
          !ownedOnly.any((b) => b.id == book.id)) {
        readBooks.add(book);
      }
    }
    final collection = [...ownedOnly, ...readBooks];
    final continueIds = _library.recentlyReadIds.where((id) {
      final book = _catalog.bookById(id) ?? ownedById[id];
      return _library.canRead(id, book: book);
    }).toList();

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SoftToBox(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Profile',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: _loadingProfile ? null : () => _refreshFromApi(),
                    icon: _loadingProfile
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.brand600,
                            ),
                          )
                        : Icon(Icons.refresh_rounded, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ),
          SoftToBox(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: GestureDetector(
                onTap: _openDetails,
                child: GlassPanel(
                  borderRadius: BorderRadius.circular(20),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [p.brand400, p.brand600],
                          ),
                        ),
                        child: Text(
                          user?.initial ?? 'G',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.displayName ?? 'Guest',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user?.email ?? 'Not signed in',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                if (user != null)
                                  _MiniChip(
                                    label: user.userSubscribe
                                        ? 'Subscribed'
                                        : 'Free',
                                    color: p.brand100,
                                    textColor: p.brand700,
                                  ),
                                if (user?.status != null &&
                                    user!.status!.isNotEmpty)
                                  _MiniChip(
                                    label: user.status!,
                                    color: p.surfaceGlass,
                                    textColor: p.textSecondary,
                                  ),
                              ],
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
          SoftToBox(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: GlassPanel(
                borderRadius: BorderRadius.circular(18),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Theme',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        const Flexible(child: ThemeModeDropdown()),
                      ],
                    ),
                    Divider(height: 20, color: p.borderSoft),
                    const DarkModeSwitchTile(),
                  ],
                ),
              ),
            ),
          ),
          SoftToBox(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: GlassPanel(
                borderRadius: BorderRadius.circular(18),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.person_outline_rounded, color: p.brand600),
                      title: Text(
                        'Profile details',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'View account info',
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: p.textMuted),
                      onTap: _openDetails,
                    ),
                    Divider(height: 1, color: p.borderSoft),
                    ListTile(
                      leading: Icon(Icons.logout_rounded, color: p.brand600),
                      title: Text(
                        'Sign out',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      onTap: _logout,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (continueIds.isNotEmpty) ...[
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  'Resume reading',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ),
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: continueIds.map((id) {
                    final book = _catalog.bookById(id);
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
          ],
          SoftToBox(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                'Purchased & unlocked',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
            ),
          ),
          if (collection.isEmpty)
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                child: Text(
                  'No purchases yet. Buy a book or subscribe from any detail page.',
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
              ),
            )
          else
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 100),
                child: BooksSwipeCarousel(
                  title: 'Your collection',
                  books: collection,
                  onBookTap: (book) {
                    if (_library.hasProgress(book.id) &&
                        _library.canRead(book.id, book: book)) {
                      _resume(book);
                    } else {
                      _openBook(book);
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/features/home/presentation/home_page.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/books_swipe_carousel.dart';
import 'package:elibra_app/shared/widgets/continue_reading_card.dart';
import 'package:elibra_app/shared/widgets/frog_reader.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/theme_picker.dart';
import 'package:url_launcher/url_launcher.dart';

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
    final s = context.s;
    if (!_auth.isLoggedIn) {
      if (!silent && mounted) {
        AppToast.info(context, s.signInToViewProfile);
      }
      return;
    }
    setState(() => _loadingProfile = true);
    if (!silent) AppToast.loading(context, s.loadingProfile);
    try {
      final user = await _auth.me();
      if (!mounted) return;
      if (!silent) {
        if (user != null) {
          AppToast.success(context, s.profileUpdated);
        } else {
          AppToast.error(context, s.errorGeneric);
        }
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (!silent) AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      if (!silent) AppToast.error(context, s.errorGeneric);
    } finally {
      if (mounted) setState(() => _loadingProfile = false);
    }
  }

  void _openDetails() {
    if (!_auth.isLoggedIn) {
      AppToast.info(context, context.s.signInToViewProfile);
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      return;
    }
    Navigator.of(context).pushNamed(AppRoutes.profileDetail);
  }

  void _resume(Book book) {
    Navigator.of(context).pushNamed(AppRoutes.bookReader, arguments: book.id);
  }

  void _openBook(Book book) {
    Navigator.of(context).pushNamed(AppRoutes.bookDetail, arguments: book.id);
  }

  Future<void> _subscribe() async {
    final s = context.s;
    if (!_auth.isLoggedIn) {
      AppToast.info(context, s.signInToSubscribe);
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
      return;
    }
    AppToast.loading(context, s.startingSubscription);
    try {
      final result = await _library.subscribe();
      if (result.checkoutUrl != null) {
        final uri = Uri.tryParse(result.checkoutUrl!);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
        if (!mounted) return;
        AppToast.info(context, s.completeCheckout);
      } else {
        await _auth.me();
        if (!mounted) return;
        AppToast.success(context, s.subscriptionActiveShort);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, s.subscribeFailed);
    }
  }

  Future<void> _logout() async {
    final s = context.s;
    AppToast.loading(context, s.signingOut);
    try {
      await _auth.logout();
      if (!mounted) return;
      AppToast.success(context, s.signedOut);
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, s.errorGeneric);
      Navigator.of(context).pushReplacementNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final user = _auth.currentUser;
    final ownedById = <String, Book>{
      for (final book in _library.purchasedBooks) book.id: book,
      for (final book in _library.ownedBooks) book.id: book,
      for (final book in _catalog.books)
        if (_library.owns(book.id) || book.hasFullAccess || book.isFree)
          book.id: book,
    };
    final purchased = [
      for (final book in _library.purchasedBooks)
        _catalog.bookById(book.id) ?? book,
    ];
    final ownedOnly = purchased.isNotEmpty
        ? purchased
        : ownedById.values.toList();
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
                    child: Row(
                      children: [
                        const ReadingFrogCharacter(size: 44, compact: true),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            s.profile,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: s.refresh,
                        onPressed: _loadingProfile
                            ? null
                            : () => _refreshFromApi(),
                        icon: _loadingProfile
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: p.brand600,
                                ),
                              )
                            : Icon(
                                Icons.refresh_rounded,
                                color: p.textSecondary,
                              ),
                      ),
                      IconButton(
                        tooltip: s.signOut,
                        onPressed: _logout,
                        icon: Icon(
                          Icons.logout_rounded,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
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
                              user?.displayName ?? s.guest,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user?.email ?? s.notSignedIn,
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
                                        ? s.subscribed
                                        : s.free,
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
                      Icon(Icons.chevron_right_rounded, color: p.textMuted),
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
                            s.theme,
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
                    Divider(height: 20, color: p.borderSoft),
                    const LanguageSwitchTile(),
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
                      leading: Icon(
                        Icons.person_outline_rounded,
                        color: p.brand600,
                      ),
                      title: Text(
                        s.profileDetails,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        s.viewAccountInfo,
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textMuted,
                      ),
                      onTap: _openDetails,
                    ),
                    Divider(height: 1, color: p.borderSoft),
                    ListTile(
                      leading: Icon(
                        Icons.notifications_outlined,
                        color: p.brand600,
                      ),
                      title: Text(
                        s.notifications,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textMuted,
                      ),
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.notifications),
                    ),
                    Divider(height: 1, color: p.borderSoft),
                    ListTile(
                      leading: Icon(
                        Icons.support_agent_rounded,
                        color: p.brand600,
                      ),
                      title: Text(
                        s.supportChat,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        s.messageAdmin,
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: p.textMuted,
                      ),
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRoutes.supportChat),
                    ),
                    Divider(height: 1, color: p.borderSoft),
                    ListTile(
                      leading: Icon(
                        Icons.workspace_premium_outlined,
                        color: p.brand600,
                      ),
                      title: Text(
                        _library.isSubscribed
                            ? s.subscriptionActiveShort
                            : s.subscribe,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        _library.isSubscribed
                            ? s.unlimitedReading
                            : s.unlockAllTitles,
                        style: TextStyle(color: p.textMuted, fontSize: 12),
                      ),
                      onTap: _library.isSubscribed ? null : _subscribe,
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
                  s.resumeReading,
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
                s.purchasedAndUnlocked,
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
                  s.noPurchasesYet,
                  style: TextStyle(color: p.textMuted, fontSize: 13),
                ),
              ),
            )
          else
            SoftToBox(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 100),
                child: BooksSwipeCarousel(
                  title: s.yourCollection,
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

import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/constants/app_spacing.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/library/playlist_store.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/api/book_content_service.dart';
import 'package:elibra_app/data/api/resource_api.dart';
import 'package:elibra_app/data/api/user_api.dart';
import 'package:elibra_app/data/models/commerce_models.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/add_to_playlist_sheet.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:elibra_app/shared/widgets/promotion_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

class BookDetailPage extends StatefulWidget {
  const BookDetailPage({super.key, required this.bookId});

  final String bookId;

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage> {
  late final TextEditingController _commentController;
  final List<Comment> _comments = [];
  final _library = LibraryStore.instance;
  final _catalog = CatalogStore.instance;
  final _playlists = PlaylistStore.instance;
  Book? _book;
  bool _loading = true;
  bool _buying = false;
  bool _subscribing = false;
  bool _savingOffline = false;
  bool _offlineReady = false;
  bool _postingComment = false;
  bool _loadingComments = false;
  bool _liking = false;

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController();
    _library.addListener(_onChanged);
    _catalog.addListener(_onChanged);
    _loadBook();
  }

  @override
  void dispose() {
    _library.removeListener(_onChanged);
    _catalog.removeListener(_onChanged);
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _loadBook() async {
    await _catalog.load();
    final book = await _catalog.ensureBook(widget.bookId, force: true);
    if (!mounted) return;
    setState(() {
      _book = book;
      _loading = false;
    });
    if (book != null) {
      await _playlists.syncLiked(book.id, liked: book.userHasLiked);
      await _refreshOfflineState(book);
    }
    _loadComments();
  }

  Future<void> _loadComments() async {
    setState(() => _loadingComments = true);
    try {
      final comments = await BooksApi.instance.fetchComments(widget.bookId);
      if (!mounted) return;
      setState(() {
        _comments
          ..clear()
          ..addAll(comments);
      });
    } on ApiException {
      // Comments endpoint may be unavailable — keep empty.
    } finally {
      if (mounted) setState(() => _loadingComments = false);
    }
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {
      _book = _catalog.bookById(widget.bookId) ?? _book;
    });
    final book = _book;
    if (book != null && _library.canRead(book.id, book: book)) {
      // ignore: unawaited_futures
      _refreshOfflineState(book);
    }
  }

  Future<void> _refreshOfflineState(Book book) async {
    final ready = await BookContentService.instance.hasOfflineCopy(book);
    if (!mounted) return;
    setState(() => _offlineReady = ready);
  }

  Future<void> _postComment() async {
    if (!_requireAuth()) return;
    final text = _commentController.text.trim();
    if (text.isEmpty || _postingComment) return;

    setState(() => _postingComment = true);
    try {
      final comment = await BooksApi.instance.postComment(widget.bookId, text);
      if (!mounted) return;
      final named = comment.userName == 'You' || comment.userName == 'Reader'
          ? Comment(
              id: comment.id,
              bookId: comment.bookId,
              userName:
                  AuthApi.instance.currentUser?.displayName ?? comment.userName,
              body: comment.body,
              timeAgo: comment.timeAgo,
            )
          : comment;
      setState(() {
        _comments.insert(0, named);
        _commentController.clear();
        final current = _book;
        if (current != null) {
          final next = current.copyWith(
            commentsCount: (current.commentsCount + 1)
                .clamp(0, 1 << 30)
                .toInt(),
          );
          _book = next;
          _catalog.upsertBook(next);
        }
      });
      AppToast.success(context, context.s.commentPosted);
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, context.s.couldNotPostComment);
    } finally {
      if (mounted) setState(() => _postingComment = false);
    }
  }

  /// Trial / buy / read require a signed-in user.
  bool _requireAuth() {
    if (AuthApi.instance.isLoggedIn) return true;
    AppToast.info(context, context.s.signInToContinue);
    Navigator.of(context).pushNamed(AppRoutes.login);
    return false;
  }

  Future<void> _confirmBuy(Book book) async {
    if (!_requireAuth()) return;
    final s = context.s;

    if (book.onSale && !book.isFree) {
      final viewOffer = await showPromotionDialog(context, book: book);
      if (viewOffer != true || !mounted) return;
    }

    PaymentOptions options = const PaymentOptions(methods: ['card']);
    if (!book.isFree) {
      AppToast.loading(context, s.loadingPaymentOptions);
      try {
        options = await CommerceApi.instance.fetchPaymentOptions(book.id);
      } on ApiException catch (e) {
        if (!mounted) return;
        AppToast.error(context, e.message);
        return;
      } catch (_) {
        if (!mounted) return;
        AppToast.error(context, s.couldNotLoadPayment);
        return;
      }
    }

    if (!mounted) return;
    final method = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final sheet = context.s;
        return _PurchaseSheet(
          title: book.isFree ? sheet.getThisBook : sheet.buyThisBook,
          subtitle: book.isFree
              ? 'Add “${book.title}” to your library for free'
              : 'Unlock forever for ${book.priceLabel}',
          confirmLabel:
              book.isFree ? sheet.getFree : '${sheet.pay} · ${book.priceLabel}',
          showPaymentMethods: !book.isFree,
          paymentOptions: options,
        );
      },
    );
    if (method == null || !mounted) return;

    setState(() => _buying = true);
    AppToast.loading(context, s.processing);
    try {
      final result = await _library.buyBookDetailed(
        book.id,
        paymentMethod: book.isFree ? null : method,
      );

      if (result.needsCheckout && result.checkoutUrl != null) {
        final uri = Uri.tryParse(result.checkoutUrl!);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
        if (!mounted) return;
        AppToast.info(context, s.completeCheckout);
        await _library.syncFromApi();
        final refreshed = await _catalog.ensureBook(book.id, force: true);
        if (refreshed != null && mounted) {
          setState(() => _book = refreshed);
        }
        return;
      }

      if (result.needsPaywayPoll && result.tranId != null) {
        final paid = await _pollPayway(
          result.tranId!,
          qrImageUrl: result.qrImageUrl,
          qrString: result.qrString,
        );
        if (!paid || !mounted) {
          if (mounted) {
            AppToast.info(context, s.waitingPayment);
          }
          return;
        }
      }

      final refreshed = result.book ??
          await _catalog.ensureBook(book.id, force: true);
      if (refreshed != null) _catalog.upsertBook(refreshed);
      await _library.syncFromApi();
      if (!mounted) return;
      setState(() => _book = refreshed ?? book.copyWith(hasFullAccess: true));
      AppToast.success(
        context,
        result.alreadyOwned ? s.alreadyInLibrary : s.addedToLibrary,
      );
      await _refreshOfflineState(_book!);
      if (!mounted) return;
      await _showUnlockedActions(_book!);
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, s.purchaseFailed);
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  Future<bool> _pollPayway(
    String tranId, {
    String? qrImageUrl,
    String? qrString,
  }) async {
    if (!mounted) return false;
    var paid = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        Future<void> poll() async {
          for (var i = 0; i < 40; i++) {
            await Future<void>.delayed(const Duration(seconds: 2));
            try {
              final status = await CommerceApi.instance.paywayStatus(tranId);
              if (status.paid) {
                paid = true;
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
                return;
              }
            } catch (_) {}
          }
          if (dialogContext.mounted) Navigator.of(dialogContext).pop();
        }

        // ignore: unawaited_futures
        poll();

        final p = dialogContext.palette;
        final s = dialogContext.s;
        return AlertDialog(
          backgroundColor: p.surfaceGlassStrong,
          title: Text(s.scanKhqr, style: TextStyle(color: p.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (qrImageUrl != null && qrImageUrl.isNotEmpty)
                Image.network(qrImageUrl, width: 180, height: 180)
              else
                Icon(Icons.qr_code_2_rounded, size: 120, color: p.textPrimary),
              if (qrString != null && qrString.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  qrString,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
              ],
              const SizedBox(height: 16),
              const CircularProgressIndicator(strokeWidth: 2),
              const SizedBox(height: 12),
              Text(
                s.waitingPayment,
                style: TextStyle(color: p.textSecondary, fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(s.cancel, style: TextStyle(color: p.brand600)),
            ),
          ],
        );
      },
    );
    return paid;
  }

  Future<void> _confirmSubscribe(Book book) async {
    if (!_requireAuth()) return;
    final s = context.s;
    final ok = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final sheet = context.s;
        return _PurchaseSheet(
          title: sheet.subscribeElibra,
          subtitle: 'Read every title for ${book.subscribeLabel}',
          confirmLabel: '${sheet.subscribe} · ${book.subscribeLabel}',
        );
      },
    );
    if (ok == null || !mounted) return;

    setState(() => _subscribing = true);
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
        await AuthApi.instance.me();
        if (!mounted) return;
        AppToast.success(context, s.subscriptionActiveShort);
        await _refreshOfflineState(book);
        if (!mounted) return;
        await _showUnlockedActions(book);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      AppToast.error(context, e.message);
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, s.subscribeFailed);
    } finally {
      if (mounted) setState(() => _subscribing = false);
    }
  }

  Future<void> _toggleLike(Book book) async {
    if (!_requireAuth()) return;
    if (_liking) return;

    final nextLiked = !book.userHasLiked;
    final optimistic = book.copyWith(
      userHasLiked: nextLiked,
      likesCount: (book.likesCount + (nextLiked ? 1 : -1))
          .clamp(0, 1 << 30)
          .toInt(),
    );
    setState(() {
      _liking = true;
      _book = optimistic;
    });
    _catalog.upsertBook(optimistic);
    await _playlists.syncLiked(book.id, liked: nextLiked);

    try {
      final updated = await CommerceApi.instance.toggleLike(book.id);
      Book result = optimistic;
      if (updated != null) {
        result = updated.copyWith(
          userHasLiked: updated.userHasLiked,
          likesCount: updated.likesCount > 0 || updated.userHasLiked != nextLiked
              ? updated.likesCount
              : optimistic.likesCount,
        );
        // Some APIs omit user_has_liked — keep optimistic flag when absent-looking.
        if (!updated.userHasLiked &&
            updated.likesCount == book.likesCount &&
            nextLiked) {
          result = updated.copyWith(
            userHasLiked: true,
            likesCount: optimistic.likesCount,
          );
        }
      } else {
        final refreshed = await _catalog.ensureBook(book.id, force: true);
        if (refreshed != null) {
          result = refreshed.copyWith(
            userHasLiked: refreshed.userHasLiked || nextLiked,
            likesCount: refreshed.likesCount > 0
                ? refreshed.likesCount
                : optimistic.likesCount,
          );
        }
      }
      _catalog.upsertBook(result);
      await _playlists.syncLiked(book.id, liked: result.userHasLiked);
      if (mounted) setState(() => _book = result);
    } on ApiException catch (e) {
      _catalog.upsertBook(book);
      await _playlists.syncLiked(book.id, liked: book.userHasLiked);
      if (mounted) {
        setState(() => _book = book);
        AppToast.error(context, e.message);
      }
    } catch (_) {
      _catalog.upsertBook(book);
      await _playlists.syncLiked(book.id, liked: book.userHasLiked);
      if (mounted) {
        setState(() => _book = book);
        AppToast.error(context, context.s.errorGeneric);
      }
    } finally {
      if (mounted) setState(() => _liking = false);
    }
  }

  void _openAddToPlaylist(Book book) {
    if (!_requireAuth()) return;
    showAddToPlaylistSheet(
      context,
      bookId: book.id,
      bookTitle: book.title,
    );
  }

  Future<void> _openReader(Book book, {bool trial = false}) async {
    if (!_requireAuth()) return;

    if (trial && !book.hasFullAccess && !_library.canRead(book.id, book: book)) {
      try {
        final updated = await BooksApi.instance.startPreview(book.id);
        if (updated != null) {
          _catalog.upsertBook(updated);
          setState(() => _book = updated);
        }
      } on ApiException {
        // Trial may work without a preview endpoint.
      }
    }

    if (!mounted) return;
    Navigator.of(context).pushNamed(
      AppRoutes.bookReader,
      arguments: trial
          ? {'bookId': book.id, 'trial': true}
          : book.id,
    );
  }

  Future<void> _saveOffline(Book book) async {
    if (!_requireAuth()) return;
    if (!_library.canRead(book.id, book: book) || _savingOffline) return;

    setState(() => _savingOffline = true);
    AppToast.loading(context, context.s.savingOffline);
    try {
      final ok = await BookContentService.instance.cacheForOffline(book);
      if (!mounted) return;
      setState(() => _offlineReady = ok);
      if (ok) {
        AppToast.success(context, context.s.savedOffline);
      } else {
        AppToast.error(context, context.s.offlineSaveFailed);
      }
    } catch (_) {
      if (!mounted) return;
      AppToast.error(context, context.s.offlineSaveFailed);
    } finally {
      if (mounted) setState(() => _savingOffline = false);
    }
  }

  Future<void> _showUnlockedActions(Book book) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final sheet = context.s;
        final p = context.palette;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            decoration: BoxDecoration(
              color: p.isDark ? p.surfaceGlassStrong : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.borderGlass),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  sheet.startReadingQuestion,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: sheet.readNow,
                  onPressed: () => Navigator.of(context).pop('read'),
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: sheet.saveOffline,
                  variant: AppButtonVariant.outline,
                  onPressed: () => Navigator.of(context).pop('offline'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(sheet.stayHere),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    if (choice == 'read') {
      await _openReader(book);
    } else if (choice == 'offline') {
      await _saveOffline(book);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    if (_loading) {
      return Scaffold(
        body: AmbientBackground(
          child: Center(
            child: CircularProgressIndicator(color: p.brand600, strokeWidth: 2),
          ),
        ),
      );
    }
    final book = _book;
    if (book == null) {
      return Scaffold(
        body: AmbientBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.bookNotFound,
                    style: TextStyle(color: p.textPrimary)),
                TextButton(
                  onPressed: () {
                    setState(() => _loading = true);
                    _loadBook();
                  },
                  child: Text(s.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final unlocked = _library.canRead(book.id, book: book);
    final showTrial = !unlocked &&
        (book.canPreview || book.freeTrialAvailable || !book.trialExpired);

    return Scaffold(
      body: AmbientBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomScrollView(
                slivers: [
                  _SliverBox(
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () =>
                                  Navigator.of(context).maybePop(),
                              icon: Icon(Icons.arrow_back_rounded,
                                  color: p.textPrimary),
                            ),
                            const Spacer(),
                            if (unlocked)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: p.brand100,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _library.owns(book.id) || book.hasFullAccess
                                      ? (book.isFree ? s.free : s.owned)
                                      : s.subscribed,
                                  style: TextStyle(
                                    color: p.brand700,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _SliverBox(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BookCover(
                            book: book,
                            width: 120,
                            height: 168,
                            borderRadius: BorderRadius.circular(18),
                            iconSize: 40,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  book.title,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                    letterSpacing: -0.3,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  book.author,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: p.brand600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    GestureDetector(
                                      onTap: _liking
                                          ? null
                                          : () => _toggleLike(book),
                                      child: _MetaChip(
                                        icon: book.userHasLiked
                                            ? Icons.favorite_rounded
                                            : Icons.favorite_border_rounded,
                                        iconColor: book.userHasLiked
                                            ? const Color(0xFFE11D48)
                                            : null,
                                        label: book.likesCount > 0
                                            ? '${book.likesCount}'
                                            : s.like,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => _openAddToPlaylist(book),
                                      child: _MetaChip(
                                        icon: Icons.playlist_add_rounded,
                                        label: s.addToPlaylist,
                                      ),
                                    ),
                                    _MetaChip(
                                      icon: Icons.menu_book_outlined,
                                      label: '${book.pages} trial pages',
                                    ),
                                    _MetaChip(
                                      icon: Icons.sell_outlined,
                                      label: book.category,
                                    ),
                                    if (book.onSale)
                                      _MetaChip(
                                        icon: Icons.local_offer_outlined,
                                        label: book.discountPercent != null
                                            ? '${book.discountPercent!.toStringAsFixed(0)}% ${s.off}'
                                            : s.sale,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  unlocked
                                      ? s.readNow
                                      : book.priceLabel,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  _SliverBox(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Text(
                        book.description.isEmpty
                            ? 'No description yet.'
                            : book.description,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  _SliverBox(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                      child: Row(
                        children: [
                          Text(
                            s.comments,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (book.commentsCount > 0 || _comments.isNotEmpty)
                            Text(
                              '(${_comments.isNotEmpty ? _comments.length : book.commentsCount})',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  _SliverBox(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: GlassPanel(
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentController,
                                style: TextStyle(
                                    color: p.textPrimary, fontSize: 14),
                                decoration: InputDecoration(
                                  hintText: s.shareThoughts,
                                  hintStyle: TextStyle(color: p.textMuted),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                                onSubmitted: (_) => _postComment(),
                              ),
                            ),
                            IconButton(
                              onPressed: _postingComment ? null : _postComment,
                              icon: _postingComment
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: p.brand600,
                                      ),
                                    )
                                  : Icon(Icons.send_rounded,
                                      color: p.brand600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_loadingComments && _comments.isEmpty)
                    _SliverBox(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.brand600,
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (_comments.isEmpty)
                    _SliverBox(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Text(
                          s.noCommentsYet,
                          style:
                              TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    _SliverBox(
                      child: Column(
                        children: [
                          for (final c in _comments)
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 12, 20, 0),
                              child: GlassPanel(
                                borderRadius: BorderRadius.circular(16),
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 14,
                                          backgroundColor: p.brand100,
                                          child: Text(
                                            c.userName.isNotEmpty
                                                ? c.userName[0].toUpperCase()
                                                : '?',
                                            style: TextStyle(
                                              color: p.brand700,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            c.userName,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: p.textPrimary,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          c.timeAgo,
                                          style: TextStyle(
                                            color: p.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      c.body,
                                      style: TextStyle(
                                        color: p.textSecondary,
                                        fontSize: 13,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const _SliverBox(child: SizedBox(height: 180)),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: GlassPanel(
                    borderRadius: BorderRadius.circular(20),
                    padding: const EdgeInsets.all(12),
                    child: unlocked
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppButton(
                                label: _library.hasProgress(book.id)
                                    ? s.continuePage(
                                        _library.displayPageFor(book.id))
                                    : s.readNow,
                                onPressed: () => _openReader(book),
                              ),
                              const SizedBox(height: 10),
                              AppButton(
                                label: _offlineReady
                                    ? s.offlineReady
                                    : s.saveOffline,
                                variant: AppButtonVariant.outline,
                                loading: _savingOffline,
                                onPressed: _offlineReady
                                    ? null
                                    : () => _saveOffline(book),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (showTrial)
                                AppButton(
                                  label: s.readTrial,
                                  variant: AppButtonVariant.outline,
                                  onPressed: () =>
                                      _openReader(book, trial: true),
                                ),
                              if (showTrial) const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppButton(
                                      label: s.subscribe,
                                      variant: AppButtonVariant.outline,
                                      loading: _subscribing,
                                      onPressed: () =>
                                          _confirmSubscribe(book),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: AppButton(
                                      label: book.isFree
                                          ? s.getFree
                                          : '${s.pay} · ${book.priceLabel}',
                                      loading: _buying,
                                      onPressed: () => _confirmBuy(book),
                                    ),
                                  ),
                                ],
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
    );
  }
}

class _SliverBox extends StatelessWidget {
  const _SliverBox({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(child: child);
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.surfaceGlass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.borderGlass),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor ?? p.brand600),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseSheet extends StatefulWidget {
  const _PurchaseSheet({
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    this.showPaymentMethods = false,
    this.paymentOptions = const PaymentOptions(methods: ['card']),
  });

  final String title;
  final String subtitle;
  final String confirmLabel;
  final bool showPaymentMethods;
  final PaymentOptions paymentOptions;

  @override
  State<_PurchaseSheet> createState() => _PurchaseSheetState();
}

class _PurchaseSheetState extends State<_PurchaseSheet> {
  late String _method;

  @override
  void initState() {
    super.initState();
    final methods = widget.paymentOptions.selectableMethods;
    _method = methods.isNotEmpty ? methods.first : 'card';
  }

  String _labelFor(String method) {
    final s = context.s;
    switch (method) {
      case 'card':
        return s.creditCard;
      case 'khqr':
      case 'stripe_khqr':
      case 'payway_khqr':
        return s.khqr;
      default:
        return method;
    }
  }

  String _subtitleFor(String method) {
    final s = context.s;
    switch (method) {
      case 'card':
        return s.cardPaySubtitle;
      case 'payway_khqr':
      case 'stripe_khqr':
      case 'khqr':
        return s.khqrPaySubtitle;
      default:
        return s.pay;
    }
  }

  Widget _logoFor(String method) {
    if (method.contains('khqr') || method == 'khqr') {
      return const _KhqrLogo();
    }
    return const _CardBrandLogo();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final methods = widget.paymentOptions.selectableMethods;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        decoration: BoxDecoration(
          color: p.isDark ? p.surfaceGlassStrong : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.borderGlass),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.subtitle,
              style: TextStyle(
                fontSize: 14,
                color: p.textSecondary,
                height: 1.4,
              ),
            ),
            if (widget.showPaymentMethods) ...[
              const SizedBox(height: 18),
              Text(
                s.paymentMethod,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              for (final m in methods) ...[
                _PaymentOptionTile(
                  selected: _method == m,
                  logo: _logoFor(m),
                  title: _labelFor(m),
                  subtitle: _subtitleFor(m),
                  onTap: () => setState(() => _method = m),
                ),
                const SizedBox(height: 8),
              ],
            ],
            const SizedBox(height: 12),
            AppButton(
              label: widget.confirmLabel,
              onPressed: () => Navigator.of(context).pop(
                widget.showPaymentMethods ? _method : 'free',
              ),
            ),
            const SizedBox(height: 8),
            AppButton(
              label: s.cancel,
              variant: AppButtonVariant.outline,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentOptionTile extends StatelessWidget {
  const _PaymentOptionTile({
    required this.selected,
    required this.logo,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final Widget logo;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected
                ? p.brand50
                : (p.isDark ? p.surfacePage : const Color(0xFFF7F8FA)),
            border: Border.all(
              color: selected ? p.brand500 : p.borderGlass,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              logo,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 22,
                color: selected ? p.brand600 : p.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visa / Mastercard style mark for card payments.
class _CardBrandLogo extends StatelessWidget {
  const _CardBrandLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 36,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: const Color(0xFF1A1F71),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 6,
            top: 8,
            child: Text(
              'VISA',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 5,
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFEB001B).withValues(alpha: 0.95),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(-5, 0),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFF79E1B).withValues(alpha: 0.9),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// KHQR / Bakong-style mark.
class _KhqrLogo extends StatelessWidget {
  const _KhqrLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 36,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF006B3F), Color(0xFF00A651)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF006B3F).withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 16),
          SizedBox(width: 3),
          Text(
            'KHQR',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

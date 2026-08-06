import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/auth/auth_api.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/constants/app_spacing.dart';
import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';
import 'package:elibra_app/shared/widgets/glass.dart';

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
  Book? _book;
  bool _loading = true;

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
    final book = await _catalog.ensureBook(widget.bookId);
    if (!mounted) return;
    setState(() {
      _book = book;
      _loading = false;
    });
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {
      _book = _catalog.bookById(widget.bookId) ?? _book;
    });
  }

  void _postComment() {
    if (!_requireAuth()) return;
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _comments.insert(
        0,
        Comment(
          id: 'local-${DateTime.now().millisecondsSinceEpoch}',
          bookId: widget.bookId,
          userName: 'You',
          body: text,
          timeAgo: 'Just now',
        ),
      );
      _commentController.clear();
    });
  }

  /// Trial / buy / read require a signed-in user.
  bool _requireAuth() {
    if (AuthApi.instance.isLoggedIn) return true;
    AppToast.info(context, 'Please sign in to continue');
    Navigator.of(context).pushNamed(AppRoutes.login);
    return false;
  }

  Future<void> _confirmBuy(Book book) async {
    if (!_requireAuth()) return;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _PurchaseSheet(
        title: 'Buy this book',
        subtitle: 'Unlock forever for ${book.priceLabel}',
        confirmLabel: 'Buy · ${book.priceLabel}',
      ),
    );
    if (ok == true) {
      _library.buyBook(book.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You own “${book.title}”. Happy reading!')),
      );
    }
  }

  Future<void> _confirmSubscribe(Book book) async {
    if (!_requireAuth()) return;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _PurchaseSheet(
        title: 'Subscribe to E-Libra',
        subtitle: 'Read every title for ${book.subscribeLabel}',
        confirmLabel: 'Subscribe · ${book.subscribeLabel}',
      ),
    );
    if (ok == true) {
      _library.subscribe();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subscription active. Enjoy unlimited reading!')),
      );
    }
  }

  void _openReader(Book book, {bool trial = false}) {
    if (!_requireAuth()) return;
    Navigator.of(context).pushNamed(
      AppRoutes.bookReader,
      arguments: trial
          ? {'bookId': book.id, 'trial': true}
          : book.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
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
            child: Text('Book not found', style: TextStyle(color: p.textPrimary)),
          ),
        ),
      );
    }

    final unlocked = _library.canRead(book.id);

    return Scaffold(
      body: AmbientBackground(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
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
                                  _library.owns(book.id) ? 'Owned' : 'Subscribed',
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
                  SliverToBoxAdapter(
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
                                    _MetaChip(icon: Icons.star_rounded, label: book.rating),
                                    _MetaChip(
                                      icon: Icons.menu_book_outlined,
                                      label: '${book.pages} pages',
                                    ),
                                    _MetaChip(
                                      icon: Icons.sell_outlined,
                                      label: book.category,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                      child: Text(
                        book.description,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.55,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                      child: Text(
                        'Comments',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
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
                                style: TextStyle(color: p.textPrimary, fontSize: 14),
                                decoration: InputDecoration(
                                  hintText: 'Share your thoughts…',
                                  hintStyle: TextStyle(color: p.textMuted),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                                onSubmitted: (_) => _postComment(),
                              ),
                            ),
                            IconButton(
                              onPressed: _postComment,
                              icon: Icon(Icons.send_rounded, color: p.brand600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_comments.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Text(
                          'No comments yet. Be the first.',
                          style: TextStyle(color: p.textMuted, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final c = _comments[index];
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                            child: GlassPanel(
                              borderRadius: BorderRadius.circular(16),
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 14,
                                        backgroundColor: p.brand100,
                                        child: Text(
                                          c.userName[0].toUpperCase(),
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
                          );
                        },
                        childCount: _comments.length,
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 180)),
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
                        ? AppButton(
                            label: _library.hasProgress(book.id)
                                ? 'Continue · page ${_library.displayPageFor(book.id)}'
                                : 'Read now',
                            onPressed: () => _openReader(book),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppButton(
                                label: 'Read trial',
                                variant: AppButtonVariant.outline,
                                onPressed: () =>
                                    _openReader(book, trial: true),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppButton(
                                      label: 'Subscribe',
                                      variant: AppButtonVariant.outline,
                                      onPressed: () =>
                                          _confirmSubscribe(book),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: AppButton(
                                      label: book.price <= 0
                                          ? 'Get free'
                                          : 'Buy · ${book.priceLabel}',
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

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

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
          Icon(icon, size: 14, color: p.brand600),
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

class _PurchaseSheet extends StatelessWidget {
  const _PurchaseSheet({
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
  });

  final String title;
  final String subtitle;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GlassPanel(
        borderRadius: BorderRadius.circular(24),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(fontSize: 14, color: p.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: confirmLabel,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 8),
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.outline,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}

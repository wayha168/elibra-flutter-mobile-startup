import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/library/playlist_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/data/models/playlist.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/glass.dart';
import 'package:flutter/material.dart';

class PlaylistDetailPage extends StatefulWidget {
  const PlaylistDetailPage({super.key, required this.playlistId});

  final String playlistId;

  @override
  State<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<PlaylistDetailPage> {
  final _store = PlaylistStore.instance;
  final _catalog = CatalogStore.instance;

  @override
  void initState() {
    super.initState();
    _store.addListener(_refresh);
    _catalog.addListener(_refresh);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshPlaylist());
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _refreshPlaylist();
  }

  Future<void> _refreshPlaylist() async {
    if (!_store.isLoaded) await _store.load();
    await _catalog.load(force: true);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _store.removeListener(_refresh);
    _catalog.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Playlist? get _playlist => _store.byId(widget.playlistId);

  Future<void> _rename(Playlist playlist) async {
    if (playlist.isLiked) return;
    final controller = TextEditingController(text: playlist.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        final p = context.palette;
        final s = context.s;
        return AlertDialog(
          backgroundColor: p.surfaceGlassStrong,
          title: Text(s.renamePlaylist, style: TextStyle(color: p.textPrimary)),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(color: p.textPrimary),
            decoration: InputDecoration(
              hintText: s.playlistNameHint,
              hintStyle: TextStyle(color: p.textMuted),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: Text(s.save, style: TextStyle(color: p.brand600)),
            ),
          ],
        );
      },
    );
    if (name == null || name.isEmpty) return;
    await _store.rename(playlist.id, name);
  }

  Future<void> _delete(Playlist playlist) async {
    if (playlist.isLiked) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        final p = context.palette;
        final s = context.s;
        return AlertDialog(
          backgroundColor: p.surfaceGlassStrong,
          title: Text(s.deletePlaylist, style: TextStyle(color: p.textPrimary)),
          content: Text(
            s.deletePlaylistConfirm(playlist.name),
            style: TextStyle(color: p.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                s.delete,
                style: const TextStyle(color: Color(0xFFE11D48)),
              ),
            ),
          ],
        );
      },
    );
    if (ok != true || !mounted) return;
    await _store.delete(playlist.id);
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  Future<void> _removeBook(Playlist playlist, Book book) async {
    await _store.removeBook(playlist.id, book.id);
    if (!mounted) return;
    AppToast.success(context, context.s.removedFromPlaylist(playlist.name));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final playlist = _playlist;

    if (playlist == null) {
      return Scaffold(
        body: AmbientBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  s.playlistNotFound,
                  style: TextStyle(color: p.textPrimary),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: Text(s.goBack),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final books = <Book>[];
    for (final id in playlist.bookIds) {
      final book = _catalog.bookById(id);
      if (book != null) books.add(book);
    }

    final title = playlist.isLiked ? s.likedBooks : playlist.name;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: p.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: s.refresh,
                      onPressed: _refreshPlaylist,
                      icon: Icon(Icons.refresh_rounded, color: p.textPrimary),
                    ),
                    if (!playlist.isLiked)
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert_rounded,
                          color: p.textPrimary,
                        ),
                        onSelected: (value) {
                          if (value == 'rename') _rename(playlist);
                          if (value == 'delete') _delete(playlist);
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'rename',
                            child: Text(s.renamePlaylist),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              s.deletePlaylist,
                              style: const TextStyle(color: Color(0xFFE11D48)),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.booksCountLabel(playlist.bookCount),
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                ),
              ),
              Expanded(
                child: books.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: GlassPanel(
                          borderRadius: BorderRadius.circular(18),
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            playlist.isLiked
                                ? s.noLikedBooksYet
                                : s.playlistEmpty,
                            style: TextStyle(
                              color: p.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                        itemCount: books.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final book = books[index];
                          return Dismissible(
                            key: ValueKey('${playlist.id}-${book.id}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFE11D48,
                                ).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFE11D48),
                              ),
                            ),
                            onDismissed: (_) => _removeBook(playlist, book),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  Navigator.of(context).pushNamed(
                                    AppRoutes.bookDetail,
                                    arguments: book.id,
                                  );
                                },
                                child: GlassPanel(
                                  borderRadius: BorderRadius.circular(16),
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      BookCover(
                                        book: book,
                                        width: 56,
                                        height: 78,
                                        borderRadius: BorderRadius.circular(10),
                                        iconSize: 22,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              book.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: p.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              book.author,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: p.brand600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: s.removeFromPlaylist,
                                        onPressed: () =>
                                            _removeBook(playlist, book),
                                        icon: Icon(
                                          Icons.remove_circle_outline_rounded,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

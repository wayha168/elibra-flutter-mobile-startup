import 'package:elibra_app/core/library/playlist_store.dart';
import 'package:elibra_app/core/l10n/app_strings.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/models/playlist.dart';
import 'package:elibra_app/shared/widgets/app_toast.dart';
import 'package:elibra_app/shared/widgets/buttons.dart';
import 'package:flutter/material.dart';

/// Pick (or create) a playlist to add [bookId] to.
Future<void> showAddToPlaylistSheet(
  BuildContext context, {
  required String bookId,
  String? bookTitle,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _AddToPlaylistSheet(
      bookId: bookId,
      bookTitle: bookTitle,
    ),
  );
}

class _AddToPlaylistSheet extends StatefulWidget {
  const _AddToPlaylistSheet({
    required this.bookId,
    this.bookTitle,
  });

  final String bookId;
  final String? bookTitle;

  @override
  State<_AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends State<_AddToPlaylistSheet> {
  final _store = PlaylistStore.instance;
  final _nameController = TextEditingController();
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_onChanged);
    if (!_store.isLoaded) {
      _store.load();
    }
  }

  @override
  void dispose() {
    _store.removeListener(_onChanged);
    _nameController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggle(Playlist playlist) async {
    final wasIn = playlist.contains(widget.bookId);
    await _store.toggleBookInPlaylist(playlist.id, widget.bookId);
    if (!mounted) return;
    AppToast.success(
      context,
      wasIn
          ? context.s.removedFromPlaylist(playlist.name)
          : context.s.addedToPlaylist(playlist.name),
    );
  }

  Future<void> _createAndAdd() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _creating) return;
    setState(() => _creating = true);
    try {
      final playlist = await _store.create(name: name);
      await _store.addBook(playlist.id, widget.bookId);
      if (!mounted) return;
      _nameController.clear();
      setState(() => _creating = false);
      AppToast.success(context, context.s.addedToPlaylist(playlist.name));
    } catch (_) {
      if (!mounted) return;
      setState(() => _creating = false);
      AppToast.error(context, context.s.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = context.s;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final playlists = _store.playlists;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        decoration: BoxDecoration(
          color: p.isDark ? p.surfaceGlassStrong : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.borderGlass),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.textMuted.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s.addToPlaylist,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            if (widget.bookTitle != null && widget.bookTitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                widget.bookTitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ],
            const SizedBox(height: 14),
            Flexible(
              child: playlists.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        s.noPlaylistsYet,
                        style: TextStyle(color: p.textMuted, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: playlists.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final playlist = playlists[index];
                        final inList = playlist.contains(widget.bookId);
                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _toggle(playlist),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: inList
                                    ? p.brand50
                                    : (p.isDark
                                        ? p.surfacePage
                                        : const Color(0xFFF7F8FA)),
                                border: Border.all(
                                  color: inList ? p.brand500 : p.borderGlass,
                                  width: inList ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    playlist.isLiked
                                        ? Icons.favorite_rounded
                                        : Icons.queue_music_rounded,
                                    color: playlist.isLiked
                                        ? const Color(0xFFE11D48)
                                        : p.brand600,
                                    size: 22,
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
                                    inList
                                        ? Icons.check_circle_rounded
                                        : Icons.add_circle_outline_rounded,
                                    color: inList ? p.brand600 : p.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 14),
            Text(
              s.newPlaylist,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    style: TextStyle(color: p.textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: s.playlistNameHint,
                      hintStyle: TextStyle(color: p.textMuted),
                      filled: true,
                      fillColor: p.isDark
                          ? p.surfacePage
                          : const Color(0xFFF7F8FA),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: p.borderGlass),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: p.borderGlass),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: p.brand500),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: (_) => _createAndAdd(),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 100,
                  child: AppButton(
                    label: s.create,
                    loading: _creating,
                    onPressed: _createAndAdd,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

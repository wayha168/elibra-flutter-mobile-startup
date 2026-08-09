import 'package:flutter/material.dart';
import 'package:elibra_app/app/router.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/theme/theme_controller.dart';
import 'package:elibra_app/data/api/user_api.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:elibra_app/shared/widgets/book_cover.dart';
import 'package:elibra_app/shared/widgets/glass.dart';

/// Search via `GET /search` with local catalog fallback.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  final _catalog = CatalogStore.instance;
  List<Book> _results = const [];
  bool _searching = false;
  String? _error;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    _catalog.load();
    _results = _catalog.books;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String raw) async {
    final query = raw.trim();
    _lastQuery = query;
    if (query.isEmpty) {
      setState(() {
        _results = _catalog.books;
        _error = null;
        _searching = false;
      });
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
    });

    try {
      final remote = await CatalogFeedApi.instance.search(
        query: query,
        type: 'books',
        limit: 30,
      );
      if (!mounted || _lastQuery != query) return;
      final results =
          remote.isNotEmpty ? remote : _catalog.searchLocal(query);
      setState(() {
        _results = results;
        _searching = false;
        if (results.isEmpty) _error = 'No results found';
      });
    } catch (_) {
      if (!mounted || _lastQuery != query) return;
      setState(() {
        _results = _catalog.searchLocal(query);
        _searching = false;
        if (_results.isEmpty) _error = 'No results found';
      });
    }
  }

  void _openBook(Book book) {
    Navigator.of(context).pushNamed(
      AppRoutes.bookDetail,
      arguments: book.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.arrow_back_rounded,
                          color: p.textPrimary),
                    ),
                    Expanded(
                      child: GlassPanel(
                        borderRadius: BorderRadius.circular(16),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TextField(
                          controller: _controller,
                          autofocus: true,
                          textInputAction: TextInputAction.search,
                          style: TextStyle(color: p.textPrimary, fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Search books, authors…',
                            hintStyle: TextStyle(color: p.textMuted),
                            border: InputBorder.none,
                            icon: Icon(Icons.search_rounded,
                                color: p.textMuted),
                            suffixIcon: _controller.text.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _controller.clear();
                                      _search('');
                                      setState(() {});
                                    },
                                    icon: Icon(Icons.close_rounded,
                                        color: p.textMuted, size: 20),
                                  ),
                          ),
                          onChanged: (v) {
                            setState(() {});
                            _search(v);
                          },
                          onSubmitted: _search,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _searching
                        ? 'Searching…'
                        : _lastQuery.isEmpty
                            ? '${_results.length} titles'
                            : '${_results.length} results for “$_lastQuery”',
                    style: TextStyle(fontSize: 13, color: p.textMuted),
                  ),
                ),
              ),
              Expanded(
                child: _searching && _results.isEmpty
                    ? Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.brand600,
                        ),
                      )
                    : _error != null && _results.isEmpty
                        ? Center(
                            child: Text(
                              _error!,
                              style: TextStyle(color: p.textSecondary),
                            ),
                          )
                        : _results.isEmpty
                            ? Center(
                                child: Text(
                                  'Try a different title or author',
                                  style: TextStyle(color: p.textMuted),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                    20, 4, 20, 24),
                                itemCount: _results.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final book = _results[index];
                                  return _SearchResultTile(
                                    book: book,
                                    onTap: () => _openBook(book),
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

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: p.brand600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${book.category} · ${book.priceLabel}',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}

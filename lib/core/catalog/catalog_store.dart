import 'package:elibra_app/data/api/images_api.dart';
import 'package:elibra_app/data/api/resource_api.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:flutter/foundation.dart';

/// In-memory catalog loaded from `/books`, `/categories`, `/authors`, `/images`.
class CatalogStore extends ChangeNotifier {
  CatalogStore._();
  static final CatalogStore instance = CatalogStore._();

  List<Book> _books = const [];
  List<BookCategory> _categories = const [];
  List<Author> _authors = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  List<Book> get books => _books;
  List<BookCategory> get categories => _categories;
  List<Author> get authors => _authors;
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  List<String> get categoryNames => [
        'All',
        ..._categories.map((c) => c.name).where((n) => n.isNotEmpty),
      ];

  List<Book> booksForCategory(String category) {
    if (category == 'All' || category.isEmpty) return _books;
    return _books.where((b) => b.category == category).toList();
  }

  Book? bookById(String id) {
    for (final b in _books) {
      if (b.id == id) return b;
    }
    return null;
  }

  Author? authorById(String id) {
    for (final a in _authors) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (_loaded && !force) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      // Load images alongside books so covers can resolve image_id → url.
      final imagesFuture =
          ImagesApi.instance.loadAll(force: force).catchError((Object _) {});
      final booksFuture = BooksApi.instance.fetchBooks();
      final catsFuture = CategoriesApi.instance.fetchCategories();
      final authorsFuture = AuthorsApi.instance.fetchAuthors().catchError(
            (_) => <Author>[],
          );

      final rawBooks = await booksFuture;
      final cats = await catsFuture;
      final authors = await authorsFuture;
      await imagesFuture;

      final authorMap = {for (final a in authors) a.id: a};
      final books = [
        for (var i = 0; i < rawBooks.length; i++)
          _withAuthor(rawBooks[i], authorMap, tone: i),
      ];

      _books = books;
      _categories = cats.where((c) => c.name.isNotEmpty).toList();
      _authors = authors;
      _loaded = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Book?> ensureBook(String id) async {
    final cached = bookById(id);
    if (cached != null) return cached;

    try {
      final book = await BooksApi.instance.fetchBook(id);
      if (book == null) return null;
      final author = authorById(book.authorId);
      final enriched = author == null || book.author != 'Unknown author'
          ? book
          : book.copyWith(author: author.name);
      _books = [..._books, enriched];
      if (enriched.imageId != null) {
        ImagesApi.instance.resolveUrl(enriched.imageId);
      }
      notifyListeners();
      return enriched;
    } catch (_) {
      return null;
    }
  }

  Book _withAuthor(Book book, Map<String, Author> authors, {required int tone}) {
    final author = authors[book.authorId];
    return book.copyWith(
      author: author?.name ?? book.author,
      tone: tone,
    );
  }
}

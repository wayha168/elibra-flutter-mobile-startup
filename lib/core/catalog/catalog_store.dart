import 'package:flutter/foundation.dart';
import 'package:elibra_app/data/api/resource_api.dart';
import 'package:elibra_app/data/models/models.dart';

/// In-memory catalog loaded from `/books`, `/categories`, `/authors`.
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
      final booksFuture = BooksApi.instance.fetchBooks();
      final catsFuture = CategoriesApi.instance.fetchCategories();
      final authorsFuture = AuthorsApi.instance.fetchAuthors().catchError(
            (_) => <Author>[],
          );

      final rawBooks = await booksFuture;
      final cats = await catsFuture;
      final authors = await authorsFuture;

      // Enrich author names when book payload only has author_id.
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
          : Book(
              id: book.id,
              title: book.title,
              author: author.name,
              authorId: book.authorId,
              category: book.category,
              categoryId: book.categoryId,
              rating: book.rating,
              pages: book.pages,
              description: book.description,
              price: book.price,
              subscribePrice: book.subscribePrice,
              tone: book.tone,
              likesCount: book.likesCount,
              hasPdf: book.hasPdf,
              canPreview: book.canPreview,
              onSale: book.onSale,
            );
      _books = [..._books, enriched];
      notifyListeners();
      return enriched;
    } catch (_) {
      return null;
    }
  }

  Book _withAuthor(Book book, Map<String, Author> authors, {required int tone}) {
    final author = authors[book.authorId];
    if (author == null && book.author != 'Unknown author') {
      return Book(
        id: book.id,
        title: book.title,
        author: book.author,
        authorId: book.authorId,
        category: book.category,
        categoryId: book.categoryId,
        rating: book.rating,
        pages: book.pages,
        description: book.description,
        price: book.price,
        subscribePrice: book.subscribePrice,
        tone: tone,
        likesCount: book.likesCount,
        hasPdf: book.hasPdf,
        canPreview: book.canPreview,
        onSale: book.onSale,
      );
    }
    return Book(
      id: book.id,
      title: book.title,
      author: author?.name ?? book.author,
      authorId: book.authorId,
      category: book.category,
      categoryId: book.categoryId,
      rating: book.rating,
      pages: book.pages,
      description: book.description,
      price: book.price,
      subscribePrice: book.subscribePrice,
      tone: tone,
      likesCount: book.likesCount,
      hasPdf: book.hasPdf,
      canPreview: book.canPreview,
      onSale: book.onSale,
    );
  }
}

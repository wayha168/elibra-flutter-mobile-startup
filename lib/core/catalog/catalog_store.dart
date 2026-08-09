import 'package:elibra_app/core/library/library_store.dart';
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
    final needle = category.trim().toLowerCase();
    if (needle.isEmpty) return _books;

    BookCategory? matched;
    for (final c in _categories) {
      if (c.id == category || c.name.trim().toLowerCase() == needle) {
        matched = c;
        break;
      }
    }

    return _books.where((b) {
      final name = b.category.trim().toLowerCase();
      if (name == needle) return true;
      if (b.categoryId.isNotEmpty) {
        if (b.categoryId == category) return true;
        if (matched != null && b.categoryId == matched.id) return true;
      }
      // Tolerate slight naming drift between /categories and nested book.category
      if (matched != null &&
          name.isNotEmpty &&
          (name.contains(matched.name.trim().toLowerCase()) ||
              matched.name.trim().toLowerCase().contains(name))) {
        return true;
      }
      return false;
    }).toList();
  }

  List<Book> get onSaleBooks =>
      _books.where((b) => b.onSale && !b.isFree).toList();

  /// Homepage promotion strip — sale books first, else featured paid titles.
  List<Book> get promotionBooks {
    final sales = onSaleBooks;
    if (sales.isNotEmpty) return sales;
    final paid = _books.where((b) => !b.isFree && b.price > 0).toList();
    paid.sort((a, b) => b.buysCount.compareTo(a.buysCount));
    return paid;
  }

  /// Top sellers by purchase count (covers from catalog).
  List<Book> topByBuys({int limit = 10}) {
    final list = [..._books]..sort((a, b) {
      final byBuys = b.buysCount.compareTo(a.buysCount);
      if (byBuys != 0) return byBuys;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    if (list.every((b) => b.buysCount <= 0)) {
      // No buy stats yet — keep a stable featured slice of paid then free.
      final paid = list.where((b) => !b.isFree).toList();
      final free = list.where((b) => b.isFree).toList();
      return [...paid, ...free].take(limit).toList();
    }
    return list.take(limit).toList();
  }

  List<Book> booksForAuthor(String authorId) {
    if (authorId.isEmpty) return const [];
    return _books.where((b) => b.authorId == authorId).toList();
  }

  List<Book> searchLocal(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _books;
    return _books.where((b) {
      return b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q) ||
          b.category.toLowerCase().contains(q) ||
          b.description.toLowerCase().contains(q);
    }).toList();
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
      // `/categories` requires auth on production; don't fail the whole catalog.
      final catsFuture = CategoriesApi.instance.fetchCategories().catchError(
            (_) => <BookCategory>[],
          );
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
      if (_categories.isEmpty) {
        _categories = _categoriesFromBooks(books);
      }
      _authors = authors;
      _loaded = true;
      await LibraryStore.instance.mergeAccessFromBooks(books);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Fallback when `/categories` is auth-gated or empty: unique nested book categories.
  List<BookCategory> _categoriesFromBooks(List<Book> books) {
    final byId = <String, BookCategory>{};
    for (final book in books) {
      final id = book.categoryId.trim();
      final name = book.category.trim();
      if (name.isEmpty) continue;
      final key = id.isNotEmpty ? id : name.toLowerCase();
      byId.putIfAbsent(
        key,
        () => BookCategory(
          id: id.isNotEmpty ? id : key,
          name: name,
        ),
      );
    }
    final list = byId.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  Future<Book?> ensureBook(String id, {bool force = false}) async {
    if (!force) {
      final cached = bookById(id);
      if (cached != null) return cached;
    }

    try {
      final book = await BooksApi.instance.fetchBook(id);
      if (book == null) return null;
      final author = authorById(book.authorId);
      final enriched = author == null || book.author != 'Unknown author'
          ? book
          : book.copyWith(author: author.name);
      final idx = _books.indexWhere((b) => b.id == id);
      if (idx >= 0) {
        final next = [..._books];
        next[idx] = enriched;
        _books = next;
      } else {
        _books = [..._books, enriched];
      }
      if (enriched.imageId != null) {
        ImagesApi.instance.resolveUrl(enriched.imageId);
      }
      if (enriched.hasFullAccess || enriched.isFree) {
        await LibraryStore.instance.markOwned(enriched.id);
      }
      notifyListeners();
      return enriched;
    } catch (_) {
      return bookById(id);
    }
  }

  void upsertBook(Book book, {bool notify = true}) {
    final idx = _books.indexWhere((b) => b.id == book.id);
    if (idx >= 0) {
      final next = [..._books];
      next[idx] = book;
      _books = next;
    } else {
      _books = [..._books, book];
    }
    if (notify) notifyListeners();
  }

  void notifyChanged() => notifyListeners();


  Book _withAuthor(Book book, Map<String, Author> authors, {required int tone}) {
    final author = authors[book.authorId];
    return book.copyWith(
      author: author?.name ?? book.author,
      tone: tone,
    );
  }
}

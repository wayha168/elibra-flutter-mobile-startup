import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/data/models/models.dart';

/// Unwraps Laravel-style paginated payloads:
/// `{ message, data: { current_page, data: [...] } }`
List<dynamic> _extractList(dynamic body, {String? altKey}) {
  if (body is List) return body;
  if (body is! Map) return const [];

  final data = body['data'];
  if (data is List) return data;
  if (data is Map) {
    final nested = data['data'];
    if (nested is List) return nested;
    for (final key in ['books', 'items', 'library', 'comments']) {
      final alt = data[key];
      if (alt is List) return alt;
    }
  }
  if (altKey != null) {
    final alt = body[altKey];
    if (alt is List) return alt;
  }
  return const [];
}

Map<String, dynamic>? _extractObject(dynamic body) {
  if (body is Map) {
    final nested = body['data'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return Map<String, dynamic>.from(body);
  }
  return null;
}

class BooksApi {
  BooksApi._();
  static final BooksApi instance = BooksApi._();

  final _api = ApiClient.instance;

  Future<List<Book>> fetchBooks({
    String? categoryId,
    String? category,
    String? search,
  }) async {
    final response = await _api.get(
      ApiConstants.books,
      queryParameters: {
        if (categoryId != null && categoryId.isNotEmpty)
          'category_id': categoryId,
        if (category != null &&
            category.isNotEmpty &&
            category != 'All' &&
            (categoryId == null || categoryId.isEmpty))
          'category': category,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final list = _extractList(response.data, altKey: 'books');
    return [
      for (var i = 0; i < list.length; i++)
        if (list[i] is Map)
          Book.fromJson(Map<String, dynamic>.from(list[i] as Map), tone: i),
    ];
  }

  Future<Book?> fetchBook(String id) async {
    final response = await _api.get('${ApiConstants.books}/$id');
    final map = _extractObject(response.data);
    if (map == null) return null;
    return Book.fromJson(map);
  }

  /// Purchase / unlock via `POST /books/{id}/buy` (matches API `buy_url`).
  Future<Book?> buyBook(String id) async {
    final response = await _api.post(ApiConstants.bookBuy(id));
    final map = _extractObject(response.data);
    if (map == null) return null;
    // Some backends return `{ book: {...} }` or the book itself.
    final bookMap = map['book'] is Map
        ? Map<String, dynamic>.from(map['book'] as Map)
        : map;
    if (bookMap.containsKey('id') || bookMap.containsKey('title')) {
      return Book.fromJson(bookMap);
    }
    return fetchBook(id);
  }

  /// Start a free trial / preview when supported.
  Future<Book?> startPreview(String id) async {
    try {
      final response = await _api.post(ApiConstants.bookPreview(id));
      final map = _extractObject(response.data);
      if (map == null) return fetchBook(id);
      final bookMap = map['book'] is Map
          ? Map<String, dynamic>.from(map['book'] as Map)
          : map;
      if (bookMap.containsKey('id') || bookMap.containsKey('title')) {
        return Book.fromJson(bookMap);
      }
      return fetchBook(id);
    } on ApiException catch (e) {
      // Preview endpoint may not exist yet — fall back to book detail.
      if (e.statusCode == 404 || e.statusCode == 405) {
        return fetchBook(id);
      }
      rethrow;
    }
  }

  Future<List<Comment>> fetchComments(String bookId) async {
    try {
      final response = await _api.get(ApiConstants.bookComments(bookId));
      final list = _extractList(response.data, altKey: 'comments');
      return list
          .whereType<Map>()
          .map(
            (e) => Comment.fromJson(
              Map<String, dynamic>.from(e),
              bookId: bookId,
            ),
          )
          .where((c) => c.body.isNotEmpty)
          .toList();
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return const [];
      rethrow;
    }
  }

  Future<Comment> postComment(String bookId, String body) async {
    final response = await _api.post(
      ApiConstants.bookComments(bookId),
      data: {'body': body, 'comment': body, 'content': body},
    );
    final map = _extractObject(response.data);
    if (map == null) {
      return Comment(
        id: 'local-${DateTime.now().millisecondsSinceEpoch}',
        bookId: bookId,
        userName: 'You',
        body: body,
        timeAgo: 'Just now',
      );
    }
    final commentMap = map['comment'] is Map
        ? Map<String, dynamic>.from(map['comment'] as Map)
        : map;
    return Comment.fromJson(commentMap, bookId: bookId);
  }

  /// Best-effort progress sync. Local store remains source of truth if API fails.
  Future<void> saveProgress(String bookId, int pageIndex) async {
    try {
      await _api.put(
        ApiConstants.bookProgress(bookId),
        data: {
          'page': pageIndex,
          'page_index': pageIndex,
          'current_page': pageIndex + 1,
        },
      );
    } on ApiException {
      // Optional endpoint — ignore.
    }
  }
}

class LibraryApi {
  LibraryApi._();
  static final LibraryApi instance = LibraryApi._();

  final _api = ApiClient.instance;

  /// Owned / unlocked titles for the signed-in user.
  /// Tries `GET /library`, then falls back to books with `has_full_access`.
  Future<List<Book>> fetchLibrary() async {
    try {
      final response = await _api.get(ApiConstants.library);
      final list = _extractList(response.data, altKey: 'books');
      return [
        for (var i = 0; i < list.length; i++)
          if (list[i] is Map)
            Book.fromJson(Map<String, dynamic>.from(list[i] as Map), tone: i),
      ];
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) {
        final books = await BooksApi.instance.fetchBooks();
        return books.where((b) => b.hasFullAccess || b.isFree).toList();
      }
      rethrow;
    }
  }

  Future<void> subscribe() async {
    await _api.post(ApiConstants.subscribe);
  }

  Future<void> unsubscribe() async {
    try {
      await _api.post(ApiConstants.unsubscribe);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) {
        await _api.delete(ApiConstants.subscribe);
        return;
      }
      rethrow;
    }
  }
}

class CategoriesApi {
  CategoriesApi._();
  static final CategoriesApi instance = CategoriesApi._();

  final _api = ApiClient.instance;

  Future<List<BookCategory>> fetchCategories() async {
    final response = await _api.get(ApiConstants.categories);
    final list = _extractList(response.data, altKey: 'categories');
    return list
        .whereType<Map>()
        .map((e) => BookCategory.fromJson(Map<String, dynamic>.from(e)))
        .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
        .toList();
  }

  Future<List<String>> fetchCategoryNames() async {
    final categories = await fetchCategories();
    return ['All', ...categories.map((c) => c.name)];
  }
}

class AuthorsApi {
  AuthorsApi._();
  static final AuthorsApi instance = AuthorsApi._();

  final _api = ApiClient.instance;

  Future<List<Author>> fetchAuthors() async {
    final response = await _api.get(ApiConstants.authors);
    final list = _extractList(response.data, altKey: 'authors');
    return list
        .whereType<Map>()
        .map((e) => Author.fromJson(Map<String, dynamic>.from(e)))
        .where((a) => a.id.isNotEmpty)
        .toList();
  }
}

import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/data/api/user_api.dart';
import 'package:elibra_app/data/models/commerce_models.dart';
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
    for (final key in [
      'books',
      'items',
      'library',
      'comments',
      'purchases',
      'orders',
    ]) {
      final alt = data[key];
      if (alt is List) return alt;
    }
  }
  if (altKey != null) {
    final alt = body[altKey];
    if (alt is List) return alt;
  }
  for (final key in ['purchases', 'books', 'items', 'library']) {
    final alt = body[key];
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

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

/// Laravel pagination meta from `{ data: { current_page, last_page, ... } }`.
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final List<T> items;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasPrev => currentPage > 1;
  bool get hasNext => currentPage < lastPage;
}

PagedResult<Map<String, dynamic>> _extractPage(
  dynamic body, {
  String? altKey,
  int fallbackPage = 1,
  int fallbackPerPage = 15,
}) {
  final list = _extractList(body, altKey: altKey);
  final maps = [
    for (final item in list)
      if (item is Map) Map<String, dynamic>.from(item),
  ];

  if (body is! Map) {
    return PagedResult(
      items: maps,
      currentPage: fallbackPage,
      lastPage: 1,
      perPage: maps.isEmpty ? fallbackPerPage : maps.length,
      total: maps.length,
    );
  }

  final data = body['data'];
  if (data is Map) {
    return PagedResult(
      items: maps,
      currentPage: _toInt(data['current_page'], fallback: fallbackPage),
      lastPage: _toInt(data['last_page'], fallback: 1),
      perPage: _toInt(data['per_page'], fallback: fallbackPerPage),
      total: _toInt(data['total'], fallback: maps.length),
    );
  }

  return PagedResult(
    items: maps,
    currentPage: fallbackPage,
    lastPage: 1,
    perPage: maps.isEmpty ? fallbackPerPage : maps.length,
    total: maps.length,
  );
}

class BooksApi {
  BooksApi._();
  static final BooksApi instance = BooksApi._();

  final _api = ApiClient.instance;

  /// One page from `GET /books?page=&per_page=`.
  Future<PagedResult<Book>> fetchBooksPage({
    int page = 1,
    int perPage = 10,
    String? categoryId,
    String? category,
    String? search,
  }) async {
    final response = await _api.get(
      ApiConstants.books,
      queryParameters: {
        'page': page,
        'per_page': perPage,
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

    final raw = _extractPage(
      response.data,
      altKey: 'books',
      fallbackPage: page,
      fallbackPerPage: perPage,
    );
    final toneBase = (page - 1) * perPage;
    return PagedResult(
      items: [
        for (var i = 0; i < raw.items.length; i++)
          Book.fromJson(raw.items[i], tone: toneBase + i),
      ],
      currentPage: raw.currentPage,
      lastPage: raw.lastPage,
      perPage: raw.perPage,
      total: raw.total,
    );
  }

  /// Fetches every API page so the catalog has the full book list.
  Future<List<Book>> fetchBooks({
    String? categoryId,
    String? category,
    String? search,
    int perPage = 50,
  }) async {
    final all = <Book>[];
    var page = 1;
    var lastPage = 1;

    do {
      final result = await fetchBooksPage(
        page: page,
        perPage: perPage,
        categoryId: categoryId,
        category: category,
        search: search,
      );
      all.addAll(result.items);
      lastPage = result.lastPage < 1 ? 1 : result.lastPage;
      page = result.currentPage + 1;
      if (result.items.isEmpty) break;
    } while (page <= lastPage);

    return all;
  }

  Future<Book?> fetchBook(String id) async {
    final response = await _api.get('${ApiConstants.books}/$id');
    final map = _extractObject(response.data);
    if (map == null) return null;
    return Book.fromJson(map);
  }

  /// Purchase / unlock via `POST /books/{id}/buy`.
  /// Prefer [CommerceApi.buyBook] when a payment method / checkout URL is needed.
  Future<Book?> buyBook(String id, {String? paymentMethod}) async {
    final result = await CommerceApi.instance.buyBook(
      id,
      paymentMethod: paymentMethod,
    );
    if (result.book != null) return result.book;
    if (result.alreadyOwned) return fetchBook(id);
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

  /// Bought titles for the signed-in user (`GET /user/purchases`).
  /// Only rows with status=paid (or equivalent) are returned.
  Future<List<Book>> fetchPurchases({int perPage = 50}) async {
    final all = <Book>[];
    final seen = <String>{};

    Future<void> walk(String path) async {
      var page = 1;
      var lastPage = 1;
      do {
        final response = await _api.get(
          path,
          queryParameters: {
            'page': page,
            'per_page': perPage,
            'status': 'paid',
          },
        );
        final pageBooks = _booksFromPurchasePayload(response.data);
        for (final book in pageBooks) {
          if (book.id.isEmpty || seen.contains(book.id)) continue;
          seen.add(book.id);
          all.add(book.copyWith(hasFullAccess: true));
        }

        final meta = _extractPage(
          response.data,
          altKey: 'purchases',
          fallbackPage: page,
          fallbackPerPage: perPage,
        );
        lastPage = meta.lastPage < 1 ? 1 : meta.lastPage;
        page = meta.currentPage + 1;
        if (pageBooks.isEmpty && meta.items.isEmpty) break;
      } while (page <= lastPage);
    }

    try {
      await walk(ApiConstants.purchases);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) {
        await walk(ApiConstants.purchasesAlt);
      } else {
        rethrow;
      }
    }

    // If primary path returned empty, try alternate once.
    if (all.isEmpty) {
      try {
        await walk(ApiConstants.purchasesAlt);
      } on ApiException {
        // keep empty
      }
    }

    return all;
  }

  /// Owned titles from purchases only (user app).
  Future<List<Book>> fetchLibrary() async {
    return fetchPurchases();
  }

  /// `POST /user/subscribe` — may return Stripe checkout URL.
  Future<SubscribeResult> subscribe() async {
    final response = await _api.post(ApiConstants.subscribe);
    final map = _extractObject(response.data) ?? {};
    return SubscribeResult.fromJson(map);
  }

  Future<void> unsubscribe() async {
    try {
      await _api.post(ApiConstants.unsubscribe);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) {
        try {
          await _api.delete(ApiConstants.subscribe);
        } on ApiException {
          // ignore
        }
        return;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> fetchUserProfile() async {
    try {
      final response = await _api.get(ApiConstants.userProfile);
      return _extractObject(response.data);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return null;
      rethrow;
    }
  }

  Future<List<String>> fetchPermissions() async {
    try {
      final response = await _api.get(ApiConstants.permissions);
      final list = _extractList(response.data, altKey: 'permissions');
      return [
        for (final item in list)
          if (item is String)
            item
          else if (item is Map)
            (item['name'] ?? item['permission'] ?? item['slug'] ?? '')
                .toString(),
      ].where((s) => s.isNotEmpty).toList();
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return const [];
      rethrow;
    }
  }
}

bool _isPaidPurchase(Map<String, dynamic> map) {
  final status = (map['status'] ??
          map['payment_status'] ??
          map['purchase_status'] ??
          '')
      .toString()
      .trim()
      .toLowerCase();
  if (status.isEmpty) return true; // assume list endpoint already filtered
  return status == 'paid' ||
      status == 'success' ||
      status == 'completed' ||
      status == 'complete' ||
      status == 'approved' ||
      status == '1' ||
      status == 'true';
}

List<Book> _booksFromPurchasePayload(dynamic body) {
  final list = _extractList(body, altKey: 'purchases');
  final books = <Book>[];
  final seen = <String>{};

  void addBook(Book book) {
    if (book.id.isEmpty || seen.contains(book.id)) return;
    seen.add(book.id);
    books.add(book.copyWith(hasFullAccess: true));
  }

  for (var i = 0; i < list.length; i++) {
    final item = list[i];
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);

    // Skip unpaid / pending rows when status is present.
    if (!_isPaidPurchase(map)) continue;

    // Nested book object (purchase / order row).
    final nested = map['book'] ?? map['item'] ?? map['product'];
    if (nested is Map) {
      final bookMap = Map<String, dynamic>.from(nested);
      // Some APIs nest book fields under book.data
      final deeper = bookMap['data'];
      final source = deeper is Map
          ? Map<String, dynamic>.from(deeper)
          : bookMap;
      if ((source['id'] ?? source['uuid'] ?? '').toString().isNotEmpty ||
          source.containsKey('title')) {
        addBook(Book.fromJson(source, tone: i));
        continue;
      }
    }

    // Direct book payload.
    if (map.containsKey('title') &&
        (map.containsKey('id') ||
            map.containsKey('author_id') ||
            map.containsKey('category_id') ||
            map.containsKey('image_id'))) {
      addBook(Book.fromJson(map, tone: i));
      continue;
    }

    // Purchase row with book_id (+ optional book fields on the row).
    final bookId = (map['book_id'] ?? map['bookId'] ?? map['id'])?.toString() ??
        '';
    if (bookId.isNotEmpty &&
        (map.containsKey('book_id') ||
            map.containsKey('bookId') ||
            map['type']?.toString() == 'purchase')) {
      addBook(
        Book(
          id: bookId,
          title: map['title']?.toString() ??
              map['book_title']?.toString() ??
              'Purchased book',
          author: map['author']?.toString() ??
              map['book_author']?.toString() ??
              'Unknown author',
          authorId: map['author_id']?.toString() ?? '',
          category: map['category']?.toString() ?? 'Purchased',
          categoryId: map['category_id']?.toString() ?? '',
          rating: '0',
          pages: 15,
          description: map['description']?.toString() ?? '',
          price: 0,
          subscribePrice: 0,
          hasFullAccess: true,
          paymentRequired: false,
          imageId: map['image_id']?.toString(),
          tone: i,
        ),
      );
    }
  }

  return books;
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

  Future<PagedResult<Author>> fetchAuthorsPage({
    int page = 1,
    int perPage = 15,
  }) async {
    final response = await _api.get(
      ApiConstants.authors,
      queryParameters: {
        'page': page,
        'per_page': perPage,
      },
    );
    final raw = _extractPage(
      response.data,
      altKey: 'authors',
      fallbackPage: page,
      fallbackPerPage: perPage,
    );
    return PagedResult(
      items: [
        for (final map in raw.items) Author.fromJson(map),
      ].where((a) => a.id.isNotEmpty).toList(),
      currentPage: raw.currentPage,
      lastPage: raw.lastPage,
      perPage: raw.perPage,
      total: raw.total,
    );
  }

  Future<List<Author>> fetchAuthors({int perPage = 50}) async {
    final all = <Author>[];
    var page = 1;
    var lastPage = 1;

    do {
      final result = await fetchAuthorsPage(page: page, perPage: perPage);
      all.addAll(result.items);
      lastPage = result.lastPage < 1 ? 1 : result.lastPage;
      page = result.currentPage + 1;
      if (result.items.isEmpty) break;
    } while (page <= lastPage);

    return all;
  }
}

import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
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

  Future<List<Book>> fetchBooks({String? categoryId, String? category}) async {
    final response = await _api.get(
      ApiConstants.books,
      queryParameters: {
        if (categoryId != null && categoryId.isNotEmpty) 'category_id': categoryId,
        if (category != null &&
            category.isNotEmpty &&
            category != 'All' &&
            (categoryId == null || categoryId.isEmpty))
          'category': category,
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

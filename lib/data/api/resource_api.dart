import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';

/// Example resource calls — use from any page.
///
/// ```dart
/// final books = await BooksApi.instance.fetchBooks();
/// ```
class BooksApi {
  BooksApi._();
  static final BooksApi instance = BooksApi._();

  final _api = ApiClient.instance;

  Future<List<dynamic>> fetchBooks({String? category}) async {
    final response = await _api.get(
      ApiConstants.books,
      queryParameters: {
        if (category != null && category.isNotEmpty && category != 'All')
          'category': category,
      },
    );

    final data = response.data;
    if (data is List) return data;
    if (data is Map) {
      final list = data['data'] ?? data['books'];
      if (list is List) return list;
    }
    return const [];
  }

  Future<Map<String, dynamic>?> fetchBook(String id) async {
    final response = await _api.get('${ApiConstants.books}/$id');
    final data = response.data;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      final nested = data['data'];
      if (nested is Map) return Map<String, dynamic>.from(nested);
      return Map<String, dynamic>.from(data);
    }
    return null;
  }
}

class SchoolsApi {
  SchoolsApi._();
  static final SchoolsApi instance = SchoolsApi._();

  final _api = ApiClient.instance;

  Future<List<dynamic>> fetchSchools() async {
    final response = await _api.get(ApiConstants.schools);
    final data = response.data;
    if (data is List) return data;
    if (data is Map) {
      final list = data['data'] ?? data['schools'];
      if (list is List) return list;
    }
    return const [];
  }
}

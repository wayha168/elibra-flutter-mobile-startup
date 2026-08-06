import 'package:flutter/foundation.dart';
import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';

/// Image row from `GET /v1/images` / `GET /v1/images/{id}`.
class ApiImage {
  const ApiImage({
    required this.id,
    required this.url,
    this.altText,
    this.imageType,
  });

  final String id;
  final String url;
  final String? altText;
  final String? imageType;

  factory ApiImage.fromJson(Map<String, dynamic> json) {
    return ApiImage(
      id: json['id']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      altText: json['alt_text']?.toString(),
      imageType: json['image_type']?.toString(),
    );
  }
}

/// Resolves book `image_id` → image `url` via `/v1/images`.
class ImagesApi extends ChangeNotifier {
  ImagesApi._();
  static final ImagesApi instance = ImagesApi._();

  final _api = ApiClient.instance;

  /// id → public image URL
  final Map<String, String> _urls = {};
  final Map<String, Future<String?>> _inflight = {};
  bool _listLoaded = false;
  bool _listLoading = false;

  String? urlFor(String? imageId) {
    if (imageId == null || imageId.isEmpty) return null;
    final url = _urls[imageId];
    if (url == null || url.isEmpty) return null;
    return url;
  }

  /// Prefetch paginated `/images` so covers can resolve by `image_id`.
  Future<void> loadAll({bool force = false}) async {
    if (_listLoading) return;
    if (_listLoaded && !force) return;
    _listLoading = true;
    try {
      var page = 1;
      var lastPage = 1;
      do {
        final response = await _api.get(
          ApiConstants.images,
          queryParameters: {'page': page, 'per_page': 50},
        );
        final root = response.data;
        if (root is! Map) break;
        final data = root['data'];
        List list;
        if (data is Map) {
          list = data['data'] is List ? data['data'] as List : const [];
          lastPage = _toInt(data['last_page'], fallback: page);
          page = _toInt(data['current_page'], fallback: page) + 1;
        } else if (data is List) {
          list = data;
          lastPage = 1;
          page = 2;
        } else {
          break;
        }

        for (final item in list) {
          if (item is! Map) continue;
          final img = ApiImage.fromJson(Map<String, dynamic>.from(item));
          if (img.id.isNotEmpty && img.url.isNotEmpty) {
            _urls[img.id] = img.url;
          }
        }
      } while (page <= lastPage);

      _listLoaded = true;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) debugPrint('ImagesApi.loadAll failed: $e');
    } finally {
      _listLoading = false;
    }
  }

  /// Resolve a single image id → url (`GET /images/{id}`), with list cache first.
  Future<String?> resolveUrl(String? imageId) async {
    if (imageId == null || imageId.isEmpty) return null;

    final cached = urlFor(imageId);
    if (cached != null) return cached;

    if (!_listLoaded && !_listLoading) {
      await loadAll();
      final fromList = urlFor(imageId);
      if (fromList != null) return fromList;
    }

    return _inflight.putIfAbsent(imageId, () => _fetchOne(imageId));
  }

  Future<String?> _fetchOne(String imageId) async {
    try {
      final response = await _api.get('${ApiConstants.images}/$imageId');
      final root = response.data;
      Map<String, dynamic>? map;
      if (root is Map) {
        final data = root['data'];
        if (data is Map) {
          map = Map<String, dynamic>.from(data);
        } else {
          map = Map<String, dynamic>.from(root);
        }
      }
      if (map == null) return null;
      final img = ApiImage.fromJson(map);
      if (img.id.isEmpty || img.url.isEmpty) return null;
      _urls[img.id.isNotEmpty ? img.id : imageId] = img.url;
      notifyListeners();
      return img.url;
    } catch (e) {
      if (kDebugMode) debugPrint('ImagesApi.resolveUrl($imageId) failed: $e');
      return null;
    } finally {
      _inflight.remove(imageId);
    }
  }

  static int _toInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }
}

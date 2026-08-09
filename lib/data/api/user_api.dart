import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/data/models/commerce_models.dart';
import 'package:elibra_app/data/models/models.dart';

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
      'recommendations',
      'popular',
      'results',
      'authors',
    ]) {
      final alt = data[key];
      if (alt is List) return alt;
    }
  }
  if (altKey != null) {
    final alt = body[altKey];
    if (alt is List) return alt;
  }
  for (final key in ['books', 'items', 'recommendations', 'results']) {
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

List<Book> _booksFromList(List<dynamic> list) {
  final books = <Book>[];
  for (var i = 0; i < list.length; i++) {
    final item = list[i];
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    final nested = map['book'];
    if (nested is Map) {
      books.add(Book.fromJson(Map<String, dynamic>.from(nested), tone: i));
    } else if (map.containsKey('title') || map.containsKey('id')) {
      books.add(Book.fromJson(map, tone: i));
    }
  }
  return books;
}

/// Recommendations, popular, search, stripe config — catalog feed endpoints.
class CatalogFeedApi {
  CatalogFeedApi._();
  static final CatalogFeedApi instance = CatalogFeedApi._();

  final _api = ApiClient.instance;

  Future<List<Book>> fetchRecommendations({int limit = 12}) async {
    try {
      final response = await _api.get(
        ApiConstants.recommendations,
        queryParameters: {'limit': limit},
      );
      return _booksFromList(_extractList(response.data, altKey: 'books'));
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return const [];
      rethrow;
    }
  }

  Future<List<Book>> fetchPopular({int limit = 12}) async {
    try {
      final response = await _api.get(
        ApiConstants.recommendationsPopular,
        queryParameters: {'limit': limit},
      );
      return _booksFromList(_extractList(response.data, altKey: 'books'));
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return const [];
      rethrow;
    }
  }

  Future<List<Book>> search({
    required String query,
    String type = 'all',
    int limit = 20,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final response = await _api.get(
      ApiConstants.search,
      queryParameters: {
        'q': q,
        'type': type,
        'limit': limit,
      },
    );
    return _booksFromList(_extractList(response.data, altKey: 'books'));
  }

  Future<List<Book>> searchTopSelling({
    String? query,
    int limit = 10,
  }) async {
    try {
      final response = await _api.get(
        ApiConstants.searchTopSelling,
        queryParameters: {
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'limit': limit,
        },
      );
      return _booksFromList(_extractList(response.data, altKey: 'books'));
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return const [];
      rethrow;
    }
  }

  Future<StripeConfig?> fetchStripeConfig() async {
    try {
      final response = await _api.get(ApiConstants.stripeConfig);
      final map = _extractObject(response.data);
      if (map == null) return null;
      return StripeConfig.fromJson(map);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) return null;
      rethrow;
    }
  }
}

/// Buy, payment-options, PayWay, request-access, like.
class CommerceApi {
  CommerceApi._();
  static final CommerceApi instance = CommerceApi._();

  final _api = ApiClient.instance;

  Future<PaymentOptions> fetchPaymentOptions(String bookId) async {
    try {
      final response = await _api.get(ApiConstants.bookPaymentOptions(bookId));
      final map = _extractObject(response.data) ?? {};
      return PaymentOptions.fromJson(map);
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 405) {
        return const PaymentOptions(
          methods: ['card', 'payway_khqr'],
          cardEnabled: true,
          khqrEnabled: true,
        );
      }
      rethrow;
    }
  }

  Future<BuyResult> buyBook(
    String bookId, {
    String? paymentMethod,
  }) async {
    final response = await _api.post(
      ApiConstants.bookBuy(bookId),
      data: {
        if (paymentMethod != null && paymentMethod.isNotEmpty)
          'payment_method': paymentMethod,
      },
    );
    final map = _extractObject(response.data) ?? {};
    return BuyResult.fromJson(map);
  }

  Future<PaywayStatus> paywayStatus(String tranId) async {
    final response = await _api.get(
      ApiConstants.paywayStatus,
      queryParameters: {'tran_id': tranId},
    );
    final map = _extractObject(response.data) ?? {};
    return PaywayStatus.fromJson(map);
  }

  Future<Book?> requestAccess(String bookId) async {
    final response = await _api.post(ApiConstants.bookRequestAccess(bookId));
    final map = _extractObject(response.data);
    if (map == null) return null;
    final bookMap = map['book'] is Map
        ? Map<String, dynamic>.from(map['book'] as Map)
        : map;
    if (bookMap.containsKey('id') || bookMap.containsKey('title')) {
      return Book.fromJson(bookMap);
    }
    return null;
  }

  Future<Book?> toggleLike(String bookId) async {
    final response = await _api.post(ApiConstants.bookLike(bookId));
    final map = _extractObject(response.data);
    if (map == null) return null;
    final bookMap = map['book'] is Map
        ? Map<String, dynamic>.from(map['book'] as Map)
        : map;
    if (bookMap.containsKey('id') || bookMap.containsKey('likes_count')) {
      return Book.fromJson(bookMap);
    }
    return null;
  }
}

class NotificationsApi {
  NotificationsApi._();
  static final NotificationsApi instance = NotificationsApi._();

  final _api = ApiClient.instance;

  Future<({List<AppNotification> items, int unreadCount})> fetch({
    int page = 1,
  }) async {
    final response = await _api.get(
      ApiConstants.notifications,
      queryParameters: {'page': page},
    );
    final body = response.data;
    final list = _extractList(body, altKey: 'notifications');
    final items = [
      for (final item in list)
        if (item is Map)
          AppNotification.fromJson(Map<String, dynamic>.from(item)),
    ];

    int unread = 0;
    if (body is Map) {
      unread = _toInt(body['unread_count']);
      final data = body['data'];
      if (data is Map) {
        unread = _toInt(data['unread_count'], fallback: unread);
      }
    }
    if (unread == 0) {
      unread = items.where((n) => !n.read).length;
    }
    return (items: items, unreadCount: unread);
  }

  Future<void> markAllRead() async {
    await _api.post(ApiConstants.notificationsReadAll);
  }

  Future<void> markRead(String id) async {
    await _api.post(ApiConstants.notificationRead(id));
  }

  int _toInt(dynamic v, {int fallback = 0}) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? fallback;
  }
}

class ChatApi {
  ChatApi._();
  static final ChatApi instance = ChatApi._();

  final _api = ApiClient.instance;

  Future<Map<String, dynamic>?> getOrCreateConversation() async {
    final response = await _api.get(ApiConstants.chat);
    return _extractObject(response.data);
  }

  Future<List<ChatMessage>> fetchMessages({
    int page = 1,
    String? currentUserId,
  }) async {
    final response = await _api.get(
      ApiConstants.chatMessages,
      queryParameters: {'page': page},
    );
    final list = _extractList(response.data, altKey: 'messages');
    return [
      for (final item in list)
        if (item is Map)
          ChatMessage.fromJson(
            Map<String, dynamic>.from(item),
            currentUserId: currentUserId,
          ),
    ];
  }

  Future<ChatMessage> sendMessage(
    String message, {
    String? currentUserId,
  }) async {
    final response = await _api.post(
      ApiConstants.chatMessages,
      data: {'message': message},
    );
    final map = _extractObject(response.data) ?? {'message': message};
    final msgMap = map['message'] is Map
        ? Map<String, dynamic>.from(map['message'] as Map)
        : map;
    return ChatMessage.fromJson(msgMap, currentUserId: currentUserId)
        .copyWithMine();
  }

  Future<void> heartbeat() async {
    try {
      await _api.post(ApiConstants.presenceHeartbeat);
    } on ApiException {
      // Optional.
    }
  }
}

extension on ChatMessage {
  ChatMessage copyWithMine() => ChatMessage(
        id: id.isEmpty ? 'local-${DateTime.now().millisecondsSinceEpoch}' : id,
        message: message,
        senderId: senderId,
        senderName: senderName ?? 'You',
        isMine: true,
        createdAt: createdAt ?? DateTime.now().toIso8601String(),
      );
}

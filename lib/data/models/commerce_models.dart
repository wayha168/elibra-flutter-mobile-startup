import 'package:elibra_app/data/models/models.dart';

/// Available checkout methods from `GET /books/{id}/payment-options`.
class PaymentOptions {
  const PaymentOptions({
    this.methods = const [],
    this.currency,
    this.amount,
    this.khqrEnabled = false,
    this.stripeEnabled = false,
    this.paywayEnabled = false,
    this.cardEnabled = true,
  });

  final List<String> methods;
  final String? currency;
  final double? amount;
  final bool khqrEnabled;
  final bool stripeEnabled;
  final bool paywayEnabled;
  final bool cardEnabled;

  bool get isEmpty => methods.isEmpty && !cardEnabled && !khqrEnabled;

  /// Normalized method keys for the buy sheet — always Card + KHQR.
  List<String> get selectableMethods {
    var card = cardEnabled || stripeEnabled;
    var khqr = khqrEnabled || paywayEnabled;
    String khqrKey = paywayEnabled ? 'payway_khqr' : 'khqr';

    for (final raw in methods) {
      final m = raw.trim().toLowerCase();
      if (m.isEmpty) continue;
      if (m.contains('payway')) {
        khqr = true;
        khqrKey = 'payway_khqr';
      } else if (m.contains('khqr')) {
        khqr = true;
        if (m.contains('stripe')) khqrKey = 'stripe_khqr';
      } else if (m.contains('card') || m == 'stripe') {
        card = true;
      }
    }

    // Default to both options so the sheet always shows Card + KHQR.
    if (!card && !khqr) {
      card = true;
      khqr = true;
      khqrKey = 'payway_khqr';
    } else {
      if (!card) card = true;
      if (!khqr) {
        khqr = true;
        khqrKey = 'payway_khqr';
      }
    }

    return [
      if (card) 'card',
      if (khqr) khqrKey,
    ];
  }

  factory PaymentOptions.fromJson(Map<String, dynamic> json) {
    final rawMethods = json['methods'] ??
        json['payment_methods'] ??
        json['options'] ??
        json['available'];
    final methods = <String>[];
    if (rawMethods is List) {
      for (final item in rawMethods) {
        if (item is String) {
          methods.add(item);
        } else if (item is Map) {
          final id = (item['id'] ?? item['method'] ?? item['code'] ?? item['name'])
              ?.toString();
          if (id != null && id.isNotEmpty) methods.add(id);
        }
      }
    }

    bool flag(dynamic v) => v == true || v == 1 || v?.toString() == '1';

    return PaymentOptions(
      methods: methods,
      currency: json['currency']?.toString(),
      amount: json['amount'] is num
          ? (json['amount'] as num).toDouble()
          : double.tryParse('${json['amount'] ?? ''}'),
      khqrEnabled: flag(json['khqr_enabled'] ?? json['khqr']),
      stripeEnabled: flag(json['stripe_enabled'] ?? json['stripe']),
      paywayEnabled: flag(json['payway_enabled'] ?? json['payway']),
      cardEnabled: json['card_enabled'] == null
          ? true
          : flag(json['card_enabled'] ?? json['card']),
    );
  }
}

/// Result of `POST /books/{id}/buy`.
class BuyResult {
  const BuyResult({
    this.book,
    this.checkoutUrl,
    this.tranId,
    this.qrString,
    this.qrImageUrl,
    this.alreadyOwned = false,
    this.message,
    this.paymentMethod,
    this.raw = const {},
  });

  final Book? book;
  final String? checkoutUrl;
  final String? tranId;
  final String? qrString;
  final String? qrImageUrl;
  final bool alreadyOwned;
  final String? message;
  final String? paymentMethod;
  final Map<String, dynamic> raw;

  bool get needsCheckout =>
      checkoutUrl != null && checkoutUrl!.trim().isNotEmpty;
  bool get needsPaywayPoll =>
      tranId != null && tranId!.trim().isNotEmpty;

  factory BuyResult.fromJson(Map<String, dynamic> json, {Book? fallbackBook}) {
    Book? book;
    final bookRaw = json['book'];
    if (bookRaw is Map) {
      book = Book.fromJson(Map<String, dynamic>.from(bookRaw));
    } else if (fallbackBook != null) {
      book = fallbackBook;
    } else if (json.containsKey('title') && json.containsKey('id')) {
      book = Book.fromJson(json);
    }

    final purchase = json['purchase'] is Map
        ? Map<String, dynamic>.from(json['purchase'] as Map)
        : null;
    final payway = json['payway'] is Map
        ? Map<String, dynamic>.from(json['payway'] as Map)
        : (json['qr'] is Map
            ? Map<String, dynamic>.from(json['qr'] as Map)
            : null);

    String? str(dynamic v) {
      if (v == null) return null;
      final s = v.toString().trim();
      return s.isEmpty || s == 'null' ? null : s;
    }

    final status = (purchase?['status'] ?? json['status'])?.toString().toLowerCase();
    final already = status == 'paid' ||
        json['already_purchased'] == true ||
        json['already_owned'] == true ||
        json['has_full_access'] == true;

    return BuyResult(
      book: book == null
          ? null
          : book.copyWith(hasFullAccess: already || book.hasFullAccess),
      checkoutUrl: str(json['checkout_url'] ??
          json['url'] ??
          json['stripe_checkout_url'] ??
          purchase?['checkout_url']),
      tranId: str(json['tran_id'] ??
          json['transaction_id'] ??
          payway?['tran_id'] ??
          purchase?['tran_id']),
      qrString: str(json['qr_string'] ??
          json['qr'] ??
          payway?['qr_string'] ??
          payway?['qr']),
      qrImageUrl: str(json['qr_image_url'] ??
          json['qr_url'] ??
          payway?['qr_image_url'] ??
          payway?['image_url']),
      alreadyOwned: already,
      message: str(json['message']),
      paymentMethod: str(json['payment_method'] ?? purchase?['payment_method']),
      raw: json,
    );
  }
}

class PaywayStatus {
  const PaywayStatus({
    required this.paid,
    this.status,
    this.message,
  });

  final bool paid;
  final String? status;
  final String? message;

  factory PaywayStatus.fromJson(Map<String, dynamic> json) {
    final status = (json['status'] ?? json['payment_status'] ?? '')
        .toString()
        .toLowerCase();
    final paid = json['paid'] == true ||
        status == 'paid' ||
        status == 'success' ||
        status == 'completed' ||
        status == 'approved';
    return PaywayStatus(
      paid: paid,
      status: status.isEmpty ? null : status,
      message: json['message']?.toString(),
    );
  }
}

class StripeConfig {
  const StripeConfig({
    this.publicKey,
    this.currency,
    this.subscriptionAmount,
    this.khqrEnabled = false,
    this.trialPages = 15,
    this.adminCommissionRate,
  });

  final String? publicKey;
  final String? currency;
  final double? subscriptionAmount;
  final bool khqrEnabled;
  final int trialPages;
  final double? adminCommissionRate;

  factory StripeConfig.fromJson(Map<String, dynamic> json) {
    return StripeConfig(
      publicKey: (json['public_key'] ?? json['publishable_key'])?.toString(),
      currency: json['currency']?.toString(),
      subscriptionAmount: json['subscription_amount'] is num
          ? (json['subscription_amount'] as num).toDouble()
          : double.tryParse('${json['subscription_amount'] ?? ''}'),
      khqrEnabled: json['khqr_enabled'] == true,
      trialPages: json['trial_pages'] is num
          ? (json['trial_pages'] as num).toInt()
          : int.tryParse('${json['trial_pages'] ?? ''}') ?? 15,
      adminCommissionRate: json['admin_commission_rate'] is num
          ? (json['admin_commission_rate'] as num).toDouble()
          : null,
    );
  }
}

class SubscribeResult {
  const SubscribeResult({
    this.checkoutUrl,
    this.subscribed = false,
    this.message,
  });

  final String? checkoutUrl;
  final bool subscribed;
  final String? message;

  factory SubscribeResult.fromJson(Map<String, dynamic> json) {
    final url = (json['checkout_url'] ?? json['url'])?.toString();
    final subscribed = json['user_subscribe'] == true ||
        json['subscribed'] == true ||
        (url == null || url.isEmpty);
    return SubscribeResult(
      checkoutUrl: (url != null && url.isNotEmpty) ? url : null,
      subscribed: subscribed && (url == null || url.isEmpty)
          ? true
          : json['user_subscribe'] == true,
      message: json['message']?.toString(),
    );
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.read = false,
    this.createdAt,
    this.type,
  });

  final String id;
  final String title;
  final String body;
  final bool read;
  final String? createdAt;
  final String? type;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map
        ? Map<String, dynamic>.from(json['data'] as Map)
        : json;
    return AppNotification(
      id: (json['id'] ?? data['id'] ?? '').toString(),
      title: (data['title'] ?? json['title'] ?? 'Notification').toString(),
      body: (data['body'] ??
              data['message'] ??
              json['body'] ??
              json['message'] ??
              '')
          .toString(),
      read: json['read_at'] != null ||
          json['read'] == true ||
          data['read'] == true,
      createdAt: (json['created_at'] ?? data['created_at'])?.toString(),
      type: (json['type'] ?? data['type'])?.toString(),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.message,
    this.senderId,
    this.senderName,
    this.isMine = false,
    this.createdAt,
  });

  final String id;
  final String message;
  final String? senderId;
  final String? senderName;
  final bool isMine;
  final String? createdAt;

  factory ChatMessage.fromJson(
    Map<String, dynamic> json, {
    String? currentUserId,
  }) {
    final sender = json['sender'] ?? json['user'];
    String? senderId;
    String? senderName;
    if (sender is Map) {
      senderId = sender['id']?.toString();
      senderName = sender['name']?.toString();
    } else {
      senderId = (json['sender_id'] ?? json['user_id'])?.toString();
      senderName = json['sender_name']?.toString();
    }
    final mine = currentUserId != null &&
        senderId != null &&
        senderId == currentUserId;
    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      message: (json['message'] ?? json['body'] ?? json['content'] ?? '')
          .toString(),
      senderId: senderId,
      senderName: senderName ?? (mine ? 'You' : 'Support'),
      isMine: mine || json['is_mine'] == true || json['from_user'] == true,
      createdAt: json['created_at']?.toString(),
    );
  }
}

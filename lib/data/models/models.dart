import 'dart:typed_data';

import 'package:elibra_app/core/network/api_constants.dart';

class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.authorId,
    required this.category,
    required this.categoryId,
    required this.rating,
    required this.pages,
    required this.description,
    required this.price,
    required this.subscribePrice,
    this.tone = 0,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.buysCount = 0,
    this.hasPdf = false,
    this.hasFullAccess = false,
    this.canPreview = false,
    this.onSale = false,
    this.paymentRequired = true,
    this.freeTrialAvailable = false,
    this.onTrial = false,
    this.trialExpired = false,
    this.userHasLiked = false,
    this.originalPrice,
    this.discountPercent,
    this.imageId,
    this.coverUrl,
    this.buyUrl,
    this.previewUrl,
    this.downloadUrl,
    this.readUrl,
    this.requestAccessUrl,
  });

  final String id;
  final String title;
  final String author;
  final String authorId;
  final String category;
  final String categoryId;
  final String rating;
  final int pages;
  final String description;
  final double price;
  final double subscribePrice;
  final int tone;
  final int likesCount;
  final int commentsCount;
  /// How many times this title has been bought (from API).
  final int buysCount;
  final bool hasPdf;
  final bool hasFullAccess;
  final bool canPreview;
  final bool onSale;
  final bool paymentRequired;
  final bool freeTrialAvailable;
  final bool onTrial;
  final bool trialExpired;
  final bool userHasLiked;
  final double? originalPrice;
  final double? discountPercent;
  final String? imageId;
  final String? coverUrl;
  final String? buyUrl;
  final String? previewUrl;
  final String? downloadUrl;
  final String? readUrl;
  final String? requestAccessUrl;

  String get priceLabel =>
      price <= 0 ? 'Free' : '\$${price.toStringAsFixed(2)}';
  String get subscribeLabel => '\$${subscribePrice.toStringAsFixed(2)}/mo';

  bool get isFree => price <= 0 || !paymentRequired;

  /// Prefer explicit cover URL, else resolve from [imageId].
  String? get resolvedCoverUrl {
    if (coverUrl != null && coverUrl!.isNotEmpty) {
      final u = coverUrl!;
      if (u.startsWith('http://') || u.startsWith('https://')) return u;
      if (u.startsWith('/')) {
        final origin =
            ApiConstants.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
        return '$origin$u';
      }
      return '${ApiConstants.baseUrl}$u';
    }
    return ApiConstants.imageUrl(imageId);
  }

  Book copyWith({
    String? author,
    String? authorId,
    int? tone,
    bool? hasFullAccess,
    bool? canPreview,
    bool? onTrial,
    bool? userHasLiked,
    int? likesCount,
    int? commentsCount,
    int? buysCount,
    String? buyUrl,
    String? previewUrl,
    String? downloadUrl,
    String? readUrl,
  }) {
    return Book(
      id: id,
      title: title,
      author: author ?? this.author,
      authorId: authorId ?? this.authorId,
      category: category,
      categoryId: categoryId,
      rating: rating,
      pages: pages,
      description: description,
      price: price,
      subscribePrice: subscribePrice,
      tone: tone ?? this.tone,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      buysCount: buysCount ?? this.buysCount,
      hasPdf: hasPdf,
      hasFullAccess: hasFullAccess ?? this.hasFullAccess,
      canPreview: canPreview ?? this.canPreview,
      onSale: onSale,
      paymentRequired: paymentRequired,
      freeTrialAvailable: freeTrialAvailable,
      onTrial: onTrial ?? this.onTrial,
      trialExpired: trialExpired,
      userHasLiked: userHasLiked ?? this.userHasLiked,
      originalPrice: originalPrice,
      discountPercent: discountPercent,
      imageId: imageId,
      coverUrl: coverUrl,
      buyUrl: buyUrl ?? this.buyUrl,
      previewUrl: previewUrl ?? this.previewUrl,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      readUrl: readUrl ?? this.readUrl,
      requestAccessUrl: requestAccessUrl,
    );
  }

  factory Book.fromJson(Map<String, dynamic> json, {int tone = 0}) {
    final category = json['category'];
    String categoryName = '';
    String categoryId = json['category_id']?.toString() ?? '';
    if (category is Map) {
      categoryName = category['name']?.toString() ?? '';
      categoryId = category['id']?.toString() ?? categoryId;
    } else if (category != null) {
      categoryName = category.toString();
    }

    final author = json['author'];
    String authorName = 'Unknown author';
    String authorId = json['author_id']?.toString() ?? '';
    if (author is Map) {
      authorName = author['name']?.toString() ?? authorName;
      authorId = author['id']?.toString() ?? authorId;
    } else if (author is String && author.isNotEmpty) {
      authorName = author;
    }

    final price = _toDouble(json['effective_price'] ?? json['price']);
    final likes = _toInt(json['likes_count']);
    final comments = _toInt(json['comments_count']);
    final buys = _toInt(
      json['purchases_count'] ??
          json['buys_count'] ??
          json['buy_count'] ??
          json['sold_count'] ??
          json['sales_count'] ??
          json['orders_count'],
    );
    final trialPages = _toInt(json['trial_pages'], fallback: 15);

    final imageId = json['image_id']?.toString();
    String? coverUrl = json['cover_url']?.toString() ??
        json['image_url']?.toString() ??
        json['cover']?.toString();
    final image = json['image'];
    if ((coverUrl == null || coverUrl.isEmpty) && image is Map) {
      coverUrl = image['url']?.toString() ??
          image['path']?.toString() ??
          image['src']?.toString();
    }

    final discountRaw = json['discount_percent'];
    final discountPercent = discountRaw is num
        ? discountRaw.toDouble()
        : double.tryParse('$discountRaw');
    final originalPrice = json['original_price'] != null
        ? _toDouble(json['original_price'])
        : null;
    final promoScope = json['promotion_scope']?.toString().trim();
    final hasPromoScope = promoScope != null && promoScope.isNotEmpty;
    final hasDiscount = discountPercent != null && discountPercent > 0;
    final priceCut = originalPrice != null &&
        originalPrice > price &&
        price > 0;
    final onSale = json['on_sale'] == true ||
        hasDiscount ||
        priceCut ||
        hasPromoScope;

    return Book(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      author: authorName,
      authorId: authorId,
      category: categoryName.isEmpty ? 'Uncategorized' : categoryName,
      categoryId: categoryId,
      rating: likes > 0 ? likes.toString() : '—',
      pages: trialPages > 0 ? trialPages : 15,
      description: json['description']?.toString() ?? '',
      price: price,
      subscribePrice: json['subscribe_price'] != null
          ? _toDouble(json['subscribe_price'])
          : (json['subscription_price'] != null
              ? _toDouble(json['subscription_price'])
              : (price > 0 ? (price / 2).clamp(2.99, price) : 4.99)),
      tone: tone,
      likesCount: likes,
      commentsCount: comments,
      buysCount: buys,
      hasPdf: json['has_pdf'] == true,
      hasFullAccess: json['has_full_access'] == true,
      canPreview: json['can_preview'] == true ||
          json['free_trial_available'] == true,
      onSale: onSale,
      paymentRequired: json['payment_required'] != false,
      freeTrialAvailable: json['free_trial_available'] == true,
      onTrial: json['on_trial'] == true,
      trialExpired: json['trial_expired'] == true,
      userHasLiked: json['user_has_liked'] == true,
      originalPrice: originalPrice,
      discountPercent: discountPercent,
      imageId: imageId,
      coverUrl: coverUrl,
      buyUrl: _nullableUrl(json['buy_url']),
      previewUrl: _nullableUrl(json['preview_url']),
      downloadUrl: _nullableUrl(json['download_url']),
      readUrl: _nullableUrl(json['read_url']),
      requestAccessUrl: _nullableUrl(json['request_access_url']),
    );
  }

  /// Clean sample reader pages (no PDF conversion).
  List<BookPage> readerPages({int? maxPages}) {
    final blurb = description.trim().isEmpty
        ? 'Open a quiet page and settle in. This sample layout keeps reading '
            'simple — clear type, calm spacing, and room to breathe.'
        : description.trim();

    final sampleBodies = <String>[
      '$title\n\nby $author\n\n$blurb',
      'Reading should feel effortless.\n\n'
          'Short paragraphs, generous margins, and a steady rhythm help the '
          'eye move without strain. Tap the page to hide or show controls; '
          'swipe to turn.\n\n'
          '$blurb',
      'A good page invites focus.\n\n'
          'Use the text size controls when you need them. Progress saves as '
          'you go, so you can pick up where you left off.\n\n'
          'Enjoy this preview of “$title”.',
    ];

    final count = (maxPages ?? pages).clamp(1, 24);
    return List.generate(count, (i) {
      final chapter = i == 0 ? 'Opening' : 'Chapter ${(i + 1) ~/ 2}';
      return BookPage(
        chapter: chapter,
        content: sampleBodies[i % sampleBodies.length],
      );
    });
  }
}

class BookCategory {
  const BookCategory({
    required this.id,
    required this.name,
    this.slug,
    this.description,
    this.parentId,
    this.imageId,
  });

  final String id;
  final String name;
  final String? slug;
  final String? description;
  final String? parentId;
  final String? imageId;

  String? get resolvedImageUrl => ApiConstants.imageUrl(imageId);

  factory BookCategory.fromJson(Map<String, dynamic> json) {
    return BookCategory(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString(),
      description: json['description']?.toString(),
      parentId: json['parent_id']?.toString(),
      imageId: json['image_id']?.toString() ??
          json['banner_image_id']?.toString(),
    );
  }
}

class Author {
  const Author({
    required this.id,
    required this.name,
    required this.booksCount,
    required this.genre,
    required this.bio,
    this.email,
    this.status,
    this.imageId,
    this.imageUrl,
    this.website,
    this.facebook,
    this.instagram,
    this.twitter,
    this.tiktok,
    this.youtube,
    this.telegram,
  });

  final String id;
  final String name;
  final String booksCount;
  final String genre;
  final String bio;
  final String? email;
  final String? status;
  final String? imageId;
  final String? imageUrl;
  final String? website;
  final String? facebook;
  final String? instagram;
  final String? twitter;
  final String? tiktok;
  final String? youtube;
  final String? telegram;

  String get subtitle => '$booksCount books · $genre';

  /// Prefer API `image_url`, else resolve from `image_id`.
  String? get resolvedImageUrl {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      final u = imageUrl!;
      if (u.startsWith('http://') || u.startsWith('https://')) return u;
      if (u.startsWith('/')) {
        final origin =
            ApiConstants.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
        return '$origin$u';
      }
      return '${ApiConstants.baseUrl}$u';
    }
    return ApiConstants.imageUrl(imageId);
  }

  factory Author.fromJson(Map<String, dynamic> json) {
    final count = json['books_count'] ?? json['booksCount'] ?? json['count'];
    return Author(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown',
      booksCount: count?.toString() ?? '0',
      genre: json['genre']?.toString() ??
          json['category']?.toString() ??
          'Author',
      bio: json['bio']?.toString() ?? json['description']?.toString() ?? '',
      email: json['email']?.toString(),
      status: json['status']?.toString(),
      imageId: json['image_id']?.toString(),
      imageUrl: json['image_url']?.toString(),
      website: json['website']?.toString(),
      facebook: json['facebook']?.toString(),
      instagram: json['instagram']?.toString(),
      twitter: json['twitter']?.toString(),
      tiktok: json['tiktok']?.toString(),
      youtube: json['youtube']?.toString(),
      telegram: json['telegram']?.toString(),
    );
  }
}

class Comment {
  const Comment({
    required this.id,
    required this.bookId,
    required this.userName,
    required this.body,
    required this.timeAgo,
  });

  final String id;
  final String bookId;
  final String userName;
  final String body;
  final String timeAgo;

  factory Comment.fromJson(Map<String, dynamic> json, {String? bookId}) {
    final user = json['user'];
    String userName = 'Reader';
    if (user is Map) {
      userName = user['name']?.toString() ??
          user['email']?.toString() ??
          userName;
    } else if (json['user_name'] != null) {
      userName = json['user_name'].toString();
    } else if (json['name'] != null) {
      userName = json['name'].toString();
    }

    final created = json['created_at']?.toString() ??
        json['time_ago']?.toString() ??
        '';

    return Comment(
      id: json['id']?.toString() ??
          'c-${DateTime.now().millisecondsSinceEpoch}',
      bookId: bookId ?? json['book_id']?.toString() ?? '',
      userName: userName,
      body: (json['body'] ?? json['comment'] ?? json['content'] ?? '')
          .toString(),
      timeAgo: _relativeTime(created),
    );
  }
}

class BookPage {
  const BookPage({
    required this.chapter,
    required this.content,
    this.imageBytes = const [],
  });

  final String chapter;
  final String content;

  /// Embedded images extracted from the PDF page (JPEG/PNG bytes).
  final List<Uint8List> imageBytes;

  bool get hasImages => imageBytes.isNotEmpty;
}

String? _nullableUrl(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  if (s.isEmpty || s == 'null') return null;
  return s;
}

String _relativeTime(String raw) {
  if (raw.isEmpty) return 'Just now';
  if (!raw.contains('T') && !raw.contains('-')) return raw;
  final dt = DateTime.tryParse(raw);
  if (dt == null) return raw;
  final diff = DateTime.now().toUtc().difference(dt.toUtc());
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${dt.day}/${dt.month}/${dt.year}';
}

double _toDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

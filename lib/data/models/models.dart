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
    this.hasPdf = false,
    this.canPreview = false,
    this.onSale = false,
    this.imageId,
    this.coverUrl,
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
  final bool hasPdf;
  final bool canPreview;
  final bool onSale;
  final String? imageId;
  final String? coverUrl;

  String get priceLabel => '\$${price.toStringAsFixed(2)}';
  String get subscribeLabel => '\$${subscribePrice.toStringAsFixed(2)}/mo';

  /// Prefer explicit cover URL, else resolve from [imageId].
  String? get resolvedCoverUrl {
    if (coverUrl != null && coverUrl!.isNotEmpty) {
      final u = coverUrl!;
      if (u.startsWith('http://') || u.startsWith('https://')) return u;
      if (u.startsWith('/')) {
        final origin = ApiConstants.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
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
      likesCount: likesCount,
      hasPdf: hasPdf,
      canPreview: canPreview,
      onSale: onSale,
      imageId: imageId,
      coverUrl: coverUrl,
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
      subscribePrice: price > 0 ? (price / 2).clamp(2.99, price) : 4.99,
      tone: tone,
      likesCount: likes,
      hasPdf: json['has_pdf'] == true,
      canPreview: json['can_preview'] == true,
      onSale: json['on_sale'] == true,
      imageId: imageId,
      coverUrl: coverUrl,
    );
  }

  /// Placeholder reader pages until a content/PDF endpoint is wired.
  List<BookPage> readerPages() {
    final chunks = <String>[];
    final text = description.trim().isEmpty
        ? 'No preview text is available for this title yet.'
        : description.trim();

    const size = 420;
    for (var i = 0; i < text.length; i += size) {
      final end = (i + size < text.length) ? i + size : text.length;
      chunks.add(text.substring(i, end));
    }
    if (chunks.isEmpty) chunks.add(text);

    final count = pages.clamp(1, 40);
    return List.generate(count, (i) {
      final chapter = 'Chapter ${(i ~/ 2) + 1}';
      final body = chunks[i % chunks.length];
      return BookPage(
        chapter: chapter,
        content: i == 0
            ? '$title\n\nby $author\n\n$body'
            : body,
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
  });

  final String id;
  final String name;
  final String? slug;
  final String? description;
  final String? parentId;

  factory BookCategory.fromJson(Map<String, dynamic> json) {
    return BookCategory(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString(),
      description: json['description']?.toString(),
      parentId: json['parent_id']?.toString(),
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
  });

  final String id;
  final String name;
  final String booksCount;
  final String genre;
  final String bio;

  String get subtitle => '$booksCount books · $genre';

  factory Author.fromJson(Map<String, dynamic> json) {
    final count = json['books_count'] ?? json['booksCount'] ?? json['count'];
    return Author(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown',
      booksCount: count?.toString() ?? '0',
      genre: json['genre']?.toString() ??
          json['category']?.toString() ??
          'Author',
      bio: json['bio']?.toString() ??
          json['description']?.toString() ??
          '',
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
}

class BookPage {
  const BookPage({
    required this.chapter,
    required this.content,
  });

  final String chapter;
  final String content;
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

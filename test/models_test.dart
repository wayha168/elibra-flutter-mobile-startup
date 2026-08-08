import 'package:elibra_app/data/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Book.fromJson', () {
    test('parses paid book access fields from API payload', () {
      final book = Book.fromJson({
        'id': 'book-1',
        'title': 'Laravel in Action',
        'description': 'Practical Laravel examples.',
        'price': 12.49,
        'effective_price': 9.99,
        'author_id': 'author-1',
        'category_id': 'cat-1',
        'image_id': 'img-1',
        'has_pdf': true,
        'has_full_access': false,
        'can_preview': true,
        'trial_pages': 12,
        'original_price': 12.49,
        'discount_percent': 20,
        'on_sale': true,
        'payment_required': true,
        'free_trial_available': true,
        'likes_count': 7,
        'comments_count': 3,
        'user_has_liked': true,
        'buy_url': 'http://localhost:8000/api/v1/books/book-1/buy',
        'download_url': 'http://localhost:8000/api/v1/books/book-1/download',
        'read_url': null,
        'category': {'id': 'cat-1', 'name': 'Programming'},
        'author': {'id': 'author-1', 'name': 'Ada'},
      });

      expect(book.id, 'book-1');
      expect(book.title, 'Laravel in Action');
      expect(book.author, 'Ada');
      expect(book.category, 'Programming');
      expect(book.price, 9.99);
      expect(book.pages, 12);
      expect(book.hasPdf, isTrue);
      expect(book.hasFullAccess, isFalse);
      expect(book.canPreview, isTrue);
      expect(book.onSale, isTrue);
      expect(book.discountPercent, 20);
      expect(book.likesCount, 7);
      expect(book.commentsCount, 3);
      expect(book.userHasLiked, isTrue);
      expect(book.buyUrl, contains('/buy'));
      expect(book.downloadUrl, contains('/download'));
      expect(book.isFree, isFalse);
      expect(book.priceLabel, r'$9.99');
    });

    test('marks free books correctly', () {
      final book = Book.fromJson({
        'id': 'free-1',
        'title': 'Open Guide',
        'price': 0,
        'payment_required': false,
        'has_full_access': true,
        'trial_pages': 15,
      });

      expect(book.isFree, isTrue);
      expect(book.priceLabel, 'Free');
      expect(book.hasFullAccess, isTrue);
    });
  });

  group('Book.readerPages', () {
    test('splits description into pages and respects maxPages', () {
      final book = Book(
        id: 'b1',
        title: 'Title',
        author: 'Author',
        authorId: 'a1',
        category: 'Fiction',
        categoryId: 'c1',
        rating: '—',
        pages: 20,
        description: 'A' * 1000,
        price: 1,
        subscribePrice: 1,
      );

      final pages = book.readerPages(maxPages: 3);
      expect(pages.length, 3);
      expect(pages.first.content, contains('Title'));
      expect(pages.first.content, contains('Author'));
    });
  });

  group('Comment.fromJson', () {
    test('parses nested user and relative time', () {
      final comment = Comment.fromJson({
        'id': 'c1',
        'body': 'Great book',
        'created_at': DateTime.now()
            .toUtc()
            .subtract(const Duration(minutes: 5))
            .toIso8601String(),
        'user': {'name': 'Sam'},
      }, bookId: 'book-1');

      expect(comment.id, 'c1');
      expect(comment.bookId, 'book-1');
      expect(comment.userName, 'Sam');
      expect(comment.body, 'Great book');
      expect(comment.timeAgo, '5m ago');
    });
  });

  group('Author.fromJson', () {
    test('maps books_count and bio', () {
      final author = Author.fromJson({
        'id': 'a1',
        'name': 'Jane',
        'books_count': 4,
        'genre': 'Sci-Fi',
        'bio': 'Writer',
      });

      expect(author.subtitle, '4 books · Sci-Fi');
      expect(author.bio, 'Writer');
    });
  });
}

class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.rating,
    required this.pages,
    this.tone = 0,
  });

  final String id;
  final String title;
  final String author;
  final String category;
  final String rating;
  final int pages;
  final int tone;
}

class School {
  const School({
    required this.id,
    required this.name,
    required this.booksCount,
    required this.status,
  });

  final String id;
  final String name;
  final String booksCount;
  final String status;

  String get subtitle => '$booksCount books · $status';
}

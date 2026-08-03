import 'package:elibra_app/data/models/models.dart';

class MockData {
  static const books = <Book>[
    Book(
      id: 'quiet-forest',
      title: 'The Quiet Forest',
      author: 'Maya Chen',
      category: 'Fiction',
      rating: '4.8',
      pages: 248,
    ),
    Book(
      id: 'atoms-stars',
      title: 'Atoms & Stars',
      author: 'Leo Park',
      category: 'Science',
      rating: '4.6',
      pages: 312,
      tone: 1,
    ),
    Book(
      id: 'river-stories',
      title: 'River Stories',
      author: 'A. Rivera',
      category: 'Fiction',
      rating: '4.7',
      pages: 198,
      tone: 2,
    ),
    Book(
      id: 'green-math',
      title: 'Green Math',
      author: 'Sofia Nguyen',
      category: 'Science',
      rating: '4.5',
      pages: 220,
      tone: 3,
    ),
    Book(
      id: 'ancient-roads',
      title: 'Ancient Roads',
      author: 'James Okoro',
      category: 'History',
      rating: '4.9',
      pages: 276,
      tone: 4,
    ),
    Book(
      id: 'tiny-heroes',
      title: 'Tiny Heroes',
      author: 'Kim Lee',
      category: 'Kids',
      rating: '4.8',
      pages: 96,
    ),
  ];

  static const schools = <School>[
    School(
      id: 'green-valley',
      name: 'Green Valley High',
      booksCount: '1,240',
      status: 'Open now',
    ),
    School(
      id: 'riverside',
      name: 'Riverside Academy',
      booksCount: '860',
      status: 'Closes 5 PM',
    ),
    School(
      id: 'oakwood',
      name: 'Oakwood School',
      booksCount: '2,100',
      status: 'Open now',
    ),
  ];

  static const categories = ['All', 'Fiction', 'Science', 'History', 'Kids'];
}

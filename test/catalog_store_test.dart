import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Book _book({
  required String id,
  required String title,
  String author = 'Author',
  String category = 'Fiction',
}) {
  return Book(
    id: id,
    title: title,
    author: author,
    authorId: 'a$id',
    category: category,
    categoryId: 'c$id',
    rating: '—',
    pages: 10,
    description: 'About $title',
    price: 5,
    subscribePrice: 3,
  );
}

void main() {
  test('CatalogStore.searchLocal matches title, author, category', () {
    final store = CatalogStore.instance;
    // Inject via upsert without hitting network.
    store.upsertBook(_book(id: '1', title: 'Laravel Guide', category: 'Programming'));
    store.upsertBook(_book(id: '2', title: 'Mystery Novel', author: 'Agatha'));
    store.upsertBook(_book(id: '3', title: 'Cooking Basics', category: 'Lifestyle'));

    final byTitle = store.searchLocal('laravel');
    expect(byTitle.map((b) => b.id), contains('1'));

    final byAuthor = store.searchLocal('agatha');
    expect(byAuthor.map((b) => b.id), contains('2'));

    final byCategory = store.searchLocal('lifestyle');
    expect(byCategory.map((b) => b.id), contains('3'));

    expect(store.searchLocal(''), isNotEmpty);
  });

  test('CatalogStore.booksForCategory filters correctly', () {
    final store = CatalogStore.instance;
    store.upsertBook(_book(id: '10', title: 'A', category: 'Fiction'));
    store.upsertBook(_book(id: '11', title: 'B', category: 'Programming'));

    final fiction = store.booksForCategory('Fiction');
    expect(fiction.any((b) => b.id == '10'), isTrue);
    expect(fiction.any((b) => b.id == '11'), isFalse);

    expect(store.booksForCategory('All').length, greaterThanOrEqualTo(2));
  });
}

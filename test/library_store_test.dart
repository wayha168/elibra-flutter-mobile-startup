import 'package:elibra_app/core/library/library_store.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Book _book({
  required String id,
  bool hasFullAccess = false,
  double price = 10,
  bool paymentRequired = true,
}) {
  return Book(
    id: id,
    title: 'T',
    author: 'A',
    authorId: 'a',
    category: 'C',
    categoryId: 'c',
    rating: '—',
    pages: 10,
    description: 'd',
    price: price,
    subscribePrice: 5,
    hasFullAccess: hasFullAccess,
    paymentRequired: paymentRequired,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LibraryStore library;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    library = LibraryStore.instance;
    await library.debugResetForTest();
    await library.load();
  });

  group('LibraryStore.canRead', () {
    test('false by default for locked book', () {
      expect(library.canRead('x'), isFalse);
    });

    test('true when subscribed', () async {
      await library.setSubscribed(true);
      expect(library.canRead('any'), isTrue);
    });

    test('true when owned', () async {
      await library.markOwned('owned-1');
      expect(library.owns('owned-1'), isTrue);
      expect(library.canRead('owned-1'), isTrue);
    });

    test('true when book has_full_access or is free', () {
      expect(
        library.canRead('f1', book: _book(id: 'f1', hasFullAccess: true)),
        isTrue,
      );
      expect(
        library.canRead(
          'f2',
          book: _book(id: 'f2', price: 0, paymentRequired: false),
        ),
        isTrue,
      );
    });
  });

  group('LibraryStore progress', () {
    test('saves and restores page index', () async {
      await library.saveProgress('b1', 4);
      expect(library.pageFor('b1'), 4);
      expect(library.displayPageFor('b1'), 5);
      expect(library.hasProgress('b1'), isTrue);
      expect(library.recentlyReadIds.first, 'b1');
    });

    test('persists across reload', () async {
      await library.markOwned('persist-1');
      await library.saveProgress('persist-1', 2);
      await library.setSubscribed(true);

      await library.load();

      expect(library.owns('persist-1'), isTrue);
      expect(library.pageFor('persist-1'), 2);
      expect(library.isSubscribed, isTrue);
    });
  });

  group('LibraryStore.mergeAccessFromBooks', () {
    test('adds free and unlocked titles', () async {
      await library.mergeAccessFromBooks([
        _book(id: 'locked', hasFullAccess: false, price: 5),
        _book(id: 'open', hasFullAccess: true),
        _book(id: 'free', price: 0, paymentRequired: false),
      ]);

      expect(library.owns('locked'), isFalse);
      expect(library.owns('open'), isTrue);
      expect(library.owns('free'), isTrue);
    });
  });
}

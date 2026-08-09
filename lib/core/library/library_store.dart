import 'dart:async';
import 'dart:convert';

import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/catalog/catalog_store.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:elibra_app/data/api/resource_api.dart';
import 'package:elibra_app/data/api/user_api.dart';
import 'package:elibra_app/data/models/commerce_models.dart';
import 'package:elibra_app/data/models/models.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Owned books + reading progress.
///
/// Ownership comes from the API (`has_full_access`, `/library`, buy/subscribe).
/// Progress is cached locally and best-effort synced to the backend.
class LibraryStore extends ChangeNotifier {
  LibraryStore._();
  static final LibraryStore instance = LibraryStore._();

  static const _ownedKey = 'elibra_owned_books';
  static const _subscribedKey = 'elibra_subscribed';
  static const _progressKey = 'elibra_reading_progress';
  static const _lastReadKey = 'elibra_last_read_at';

  final Set<String> _ownedBookIds = {};
  final Map<String, Book> _ownedBooks = {};
  final Map<String, Book> _purchasedBooks = {};
  final Map<String, int> _progress = {};
  final Map<String, int> _lastReadAt = {};
  bool _subscribed = false;
  bool _loaded = false;
  bool _syncing = false;
  String? _syncError;

  bool get isLoaded => _loaded;
  bool get isSubscribed => _subscribed;
  bool get isSyncing => _syncing;
  String? get syncError => _syncError;

  Set<String> get ownedBookIds => Set.unmodifiable(_ownedBookIds);

  /// Books from `GET /user/purchases` only (paid buys).
  List<Book> get purchasedBooks {
    final list = _purchasedBooks.values.toList();
    list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return list;
  }

  /// Purchased + free/full-access unlocked titles for reading access.
  List<Book> get ownedBooks {
    final list = _ownedBooks.values.toList();
    list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return list;
  }

  bool canRead(String bookId, {Book? book}) {
    if (_subscribed) return true;
    if (_ownedBookIds.contains(bookId)) return true;
    if (book != null && (book.hasFullAccess || book.isFree)) return true;
    return false;
  }

  bool owns(String bookId) => _ownedBookIds.contains(bookId);

  bool hasProgress(String bookId) => _progress.containsKey(bookId);

  /// Zero-based page index last left on.
  int pageFor(String bookId) => _progress[bookId] ?? 0;

  /// 1-based page for UI labels.
  int displayPageFor(String bookId) => pageFor(bookId) + 1;

  /// Books with reading history, newest activity first.
  List<String> get recentlyReadIds {
    final ids = _lastReadAt.keys.toList()
      ..sort((a, b) => (_lastReadAt[b] ?? 0).compareTo(_lastReadAt[a] ?? 0));
    return ids;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _ownedBookIds
      ..clear()
      ..addAll(prefs.getStringList(_ownedKey) ?? const []);
    _subscribed = prefs.getBool(_subscribedKey) ?? false;
    _progress
      ..clear()
      ..addAll(_decodeIntMap(prefs.getString(_progressKey)));
    _lastReadAt
      ..clear()
      ..addAll(_decodeIntMap(prefs.getString(_lastReadKey)));
    _loaded = true;
    notifyListeners();

    if (TokenStore.instance.hasToken) {
      // Ignore errors on cold start — UI can pull-to-refresh.
      // ignore: unawaited_futures
      syncFromApi();
    }
  }

  /// Pull paid purchases from `GET /user/purchases`.
  Future<void> syncFromApi() async {
    if (!TokenStore.instance.hasToken) return;
    if (_syncing) return;

    _syncing = true;
    _syncError = null;
    notifyListeners();

    try {
      // Ensure catalog is available so thin purchase rows can get covers.
      if (!CatalogStore.instance.loaded) {
        await CatalogStore.instance.load();
      }

      final purchases = await LibraryApi.instance.fetchPurchases();
      final purchased = <String, Book>{};
      final ids = <String>{};
      final books = <String, Book>{};

      for (final book in purchases) {
        if (book.id.isEmpty) continue;
        final owned = book.copyWith(hasFullAccess: true);
        final rich = CatalogStore.instance.bookById(owned.id) ?? owned;
        final finalBook = rich.copyWith(hasFullAccess: true);
        purchased[finalBook.id] = finalBook;
        ids.add(finalBook.id);
        books[finalBook.id] = finalBook;
      }

      // Free / full-access catalog titles stay readable, but are not "purchased".
      for (final book in CatalogStore.instance.books) {
        if (!(book.hasFullAccess || book.isFree) || book.id.isEmpty) continue;
        ids.add(book.id);
        books.putIfAbsent(book.id, () => book.copyWith(hasFullAccess: true));
      }

      _purchasedBooks
        ..clear()
        ..addAll(purchased);
      _ownedBookIds
        ..clear()
        ..addAll(ids);
      _ownedBooks
        ..clear()
        ..addAll(books);
      await _persistOwned();

      final toUpsert = books.values.toList();
      scheduleMicrotask(() {
        for (final book in toUpsert) {
          CatalogStore.instance.upsertBook(book, notify: false);
        }
        CatalogStore.instance.notifyChanged();
      });
    } on ApiException catch (e) {
      _syncError = e.message;
    } catch (e) {
      _syncError = e.toString();
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  /// Merge access flags from a freshly loaded catalog list.
  Future<void> mergeAccessFromBooks(Iterable<Book> books) async {
    var changed = false;
    for (final book in books) {
      if ((book.hasFullAccess || book.isFree) &&
          book.id.isNotEmpty) {
        if (!_ownedBookIds.contains(book.id)) {
          _ownedBookIds.add(book.id);
          changed = true;
        }
        _ownedBooks[book.id] = book.copyWith(hasFullAccess: true);
      }
    }
    if (changed) {
      await _persistOwned();
      notifyListeners();
    }
  }

  Future<Book?> buyBook(
    String bookId, {
    String? paymentMethod,
  }) async {
    final result = await CommerceApi.instance.buyBook(
      bookId,
      paymentMethod: paymentMethod,
    );
    if (result.alreadyOwned || result.book != null) {
      final id = result.book?.id ?? bookId;
      _ownedBookIds.add(id);
      if (result.book != null) {
        final rich =
            CatalogStore.instance.bookById(id) ?? result.book!;
        final owned = rich.copyWith(hasFullAccess: true);
        _ownedBooks[id] = owned;
        _purchasedBooks[id] = owned;
      }
      await _persistOwned();
      notifyListeners();
    }
    // Always refresh purchases after buy attempt (covers async PayWay/Stripe).
    // ignore: unawaited_futures
    syncFromApi();
    return result.book;
  }

  Future<BuyResult> buyBookDetailed(
    String bookId, {
    String? paymentMethod,
  }) async {
    final result = await CommerceApi.instance.buyBook(
      bookId,
      paymentMethod: paymentMethod,
    );
    if (result.alreadyOwned ||
        (result.book != null && !result.needsCheckout && !result.needsPaywayPoll)) {
      final id = result.book?.id ?? bookId;
      _ownedBookIds.add(id);
      if (result.book != null) {
        final rich =
            CatalogStore.instance.bookById(id) ?? result.book!;
        final owned = rich.copyWith(hasFullAccess: true);
        _ownedBooks[id] = owned;
        _purchasedBooks[id] = owned;
      }
      await _persistOwned();
      notifyListeners();
      await syncFromApi();
    }
    return result;
  }

  Future<SubscribeResult> subscribe() async {
    final result = await LibraryApi.instance.subscribe();
    if (result.subscribed && result.checkoutUrl == null) {
      await setSubscribed(true);
    }
    return result;
  }

  Future<void> markOwned(String bookId) async {
    if (bookId.isEmpty || _ownedBookIds.contains(bookId)) return;
    _ownedBookIds.add(bookId);
    final fromCatalog = CatalogStore.instance.bookById(bookId);
    if (fromCatalog != null) {
      _ownedBooks[bookId] = fromCatalog.copyWith(hasFullAccess: true);
    }
    await _persistOwned();
    notifyListeners();
  }

  Future<void> setSubscribed(bool value) async {
    _subscribed = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_subscribedKey, value);
  }

  Future<void> unsubscribe() async {
    await LibraryApi.instance.unsubscribe();
    await setSubscribed(false);
  }

  /// Persist page (0-based) and mark as recently read.
  Future<void> saveProgress(String bookId, int pageIndex) async {
    final safe = pageIndex < 0 ? 0 : pageIndex;
    _progress[bookId] = safe;
    _lastReadAt[bookId] = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, jsonEncode(_progress));
    await prefs.setString(_lastReadKey, jsonEncode(_lastReadAt));
    // Best-effort server sync (optional endpoint).
    // ignore: unawaited_futures
    BooksApi.instance.saveProgress(bookId, safe);
  }

  Future<void> _persistOwned() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_ownedKey, _ownedBookIds.toList());
  }

  /// Clears purchase/subscription cache when the user signs out.
  Future<void> clearSessionData() async {
    _ownedBookIds.clear();
    _ownedBooks.clear();
    _purchasedBooks.clear();
    _subscribed = false;
    _syncError = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_ownedKey);
    await prefs.setBool(_subscribedKey, false);
    notifyListeners();
  }

  /// Clears in-memory + prefs state for unit tests.
  @visibleForTesting
  Future<void> debugResetForTest() async {
    _ownedBookIds.clear();
    _progress.clear();
    _lastReadAt.clear();
    _subscribed = false;
    _loaded = false;
    _syncing = false;
    _syncError = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_ownedKey);
    await prefs.remove(_subscribedKey);
    await prefs.remove(_progressKey);
    await prefs.remove(_lastReadKey);
    notifyListeners();
  }

  Map<String, int> _decodeIntMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map(
        (key, value) => MapEntry(
          key.toString(),
          value is int ? value : int.tryParse('$value') ?? 0,
        ),
      );
    } catch (_) {
      return {};
    }
  }
}

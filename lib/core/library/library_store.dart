import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local unlock state + reading progress (mock commerce / resume).
class LibraryStore extends ChangeNotifier {
  LibraryStore._();
  static final LibraryStore instance = LibraryStore._();

  static const _ownedKey = 'elibra_owned_books';
  static const _subscribedKey = 'elibra_subscribed';
  static const _progressKey = 'elibra_reading_progress';
  static const _lastReadKey = 'elibra_last_read_at';

  final Set<String> _ownedBookIds = {};
  final Map<String, int> _progress = {};
  final Map<String, int> _lastReadAt = {};
  bool _subscribed = false;
  bool _loaded = false;

  bool get isLoaded => _loaded;
  bool get isSubscribed => _subscribed;

  Set<String> get ownedBookIds => Set.unmodifiable(_ownedBookIds);

  bool canRead(String bookId) => _subscribed || _ownedBookIds.contains(bookId);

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
  }

  Future<void> buyBook(String bookId) async {
    _ownedBookIds.add(bookId);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_ownedKey, _ownedBookIds.toList());
  }

  Future<void> setSubscribed(bool value) async {
    _subscribed = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_subscribedKey, value);
  }

  Future<void> subscribe() => setSubscribed(true);

  Future<void> unsubscribe() => setSubscribed(false);

  /// Persist page (0-based) and mark as recently read.
  Future<void> saveProgress(String bookId, int pageIndex) async {
    final safe = pageIndex < 0 ? 0 : pageIndex;
    _progress[bookId] = safe;
    _lastReadAt[bookId] = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_progressKey, jsonEncode(_progress));
    await prefs.setString(_lastReadKey, jsonEncode(_lastReadAt));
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

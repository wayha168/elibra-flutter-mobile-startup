import 'dart:convert';

import 'package:elibra_app/data/models/playlist.dart';
import 'package:elibra_app/data/api/playlist_api.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local playlists + system “Liked” book list.
///
/// Persisted in SharedPreferences so lists survive restarts without a
/// dedicated backend playlist API.
class PlaylistStore extends ChangeNotifier {
  PlaylistStore._();
  static final PlaylistStore instance = PlaylistStore._();

  static const _storageKey = 'elibra_playlists_v1';
  static const likedId = 'liked';

  final List<Playlist> _playlists = [];
  bool _loaded = false;
  String? _accountId;

  bool get isLoaded => _loaded;

  List<Playlist> get playlists => List.unmodifiable(_playlists);

  Playlist get likedPlaylist {
    for (final p in _playlists) {
      if (p.isLiked || p.id == likedId) return p;
    }
    return const Playlist(
      id: likedId,
      name: 'Liked',
      bookIds: [],
      updatedAtMs: 0,
      isLiked: true,
    );
  }

  List<Playlist> get customPlaylists =>
      _playlists.where((p) => !p.isLiked && p.id != likedId).toList();

  Playlist? byId(String id) {
    for (final p in _playlists) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Playlist> playlistsContaining(String bookId) {
    return [
      for (final p in _playlists)
        if (p.contains(bookId)) p,
    ];
  }

  Future<void> load({String? accountId, bool force = false}) async {
    if (_loaded && !force && _accountId == accountId) return;
    final prefs = await SharedPreferences.getInstance();
    _accountId = accountId;
    final storageKey = accountId == null || accountId.isEmpty
        ? '${_storageKey}_guest'
        : '${_storageKey}_${_safeKey(accountId)}';
    final raw = prefs.getString(storageKey);
    _playlists.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final p = Playlist.fromJson(Map<String, dynamic>.from(item));
              if (p.id.isNotEmpty) _playlists.add(p);
            }
          }
        }
      } catch (_) {
        // Corrupt cache — start fresh with Liked list.
      }
    }
    _ensureLiked();
    if (_accountId != null && _accountId!.isNotEmpty) {
      try {
        final remote = await PlaylistApi.instance.fetchPlaylists();
        _playlists
          ..clear()
          ..addAll(remote);
        _ensureLiked();
        await _persist();
      } catch (_) {
        // Keep the account cache available when the API is offline or absent.
      }
    }
    _loaded = true;
    notifyListeners();
  }

  static String _safeKey(String value) =>
      value.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

  void _ensureLiked() {
    final hasLiked = _playlists.any((p) => p.isLiked || p.id == likedId);
    if (!hasLiked) {
      _playlists.insert(
        0,
        Playlist(
          id: likedId,
          name: 'Liked',
          bookIds: const [],
          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          isLiked: true,
        ),
      );
    } else {
      // Keep Liked first and mark as system list.
      final idx = _playlists.indexWhere((p) => p.isLiked || p.id == likedId);
      if (idx >= 0) {
        final liked = _playlists.removeAt(idx);
        _playlists.insert(
          0,
          Playlist(
            id: likedId,
            name: liked.name.isEmpty ? 'Liked' : liked.name,
            bookIds: liked.bookIds,
            updatedAtMs: liked.updatedAtMs,
            isLiked: true,
          ),
        );
      }
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode([for (final p in _playlists) p.toJson()]);
    final storageKey = _accountId == null || _accountId!.isEmpty
        ? '${_storageKey}_guest'
        : '${_storageKey}_${_safeKey(_accountId!)}';
    await prefs.setString(storageKey, payload);
  }

  Future<Playlist> create({required String name}) async {
    final trimmed = name.trim();
    var playlist = Playlist(
      id: 'pl-${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed.isEmpty ? 'My playlist' : trimmed,
      bookIds: const [],
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_accountId != null && _accountId!.isNotEmpty) {
      try {
        final remote = await PlaylistApi.instance.create(playlist.name);
        if (remote != null && remote.id.isNotEmpty) playlist = remote;
      } catch (_) {
        // Cache locally until the API is available.
      }
    }
    _playlists.add(playlist);
    await _persist();
    notifyListeners();
    return playlist;
  }

  Future<void> rename(String id, String name) async {
    final idx = _playlists.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    final current = _playlists[idx];
    if (current.isLiked) return;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    _playlists[idx] = current.copyWith(
      name: trimmed,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_accountId != null && _accountId!.isNotEmpty) {
      try {
        await PlaylistApi.instance.rename(id, trimmed);
      } catch (_) {}
    }
    await _persist();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    final idx = _playlists.indexWhere((p) => p.id == id);
    if (idx < 0) return;
    if (_playlists[idx].isLiked) return;
    _playlists.removeAt(idx);
    if (_accountId != null && _accountId!.isNotEmpty) {
      try {
        await PlaylistApi.instance.delete(id);
      } catch (_) {}
    }
    await _persist();
    notifyListeners();
  }

  Future<bool> addBook(String playlistId, String bookId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0 || bookId.isEmpty) return false;
    final current = _playlists[idx];
    if (current.contains(bookId)) return false;
    _playlists[idx] = current.copyWith(
      bookIds: [...current.bookIds, bookId],
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_accountId != null && _accountId!.isNotEmpty) {
      try {
        await PlaylistApi.instance.addBook(playlistId, bookId);
      } catch (_) {}
    }
    await _persist();
    notifyListeners();
    return true;
  }

  Future<bool> removeBook(String playlistId, String bookId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx < 0) return false;
    final current = _playlists[idx];
    if (!current.contains(bookId)) return false;
    _playlists[idx] = current.copyWith(
      bookIds: [
        for (final id in current.bookIds)
          if (id != bookId) id,
      ],
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    if (_accountId != null && _accountId!.isNotEmpty) {
      try {
        await PlaylistApi.instance.removeBook(playlistId, bookId);
      } catch (_) {}
    }
    await _persist();
    notifyListeners();
    return true;
  }

  Future<void> toggleBookInPlaylist(String playlistId, String bookId) async {
    final p = byId(playlistId);
    if (p == null) return;
    if (p.contains(bookId)) {
      await removeBook(playlistId, bookId);
    } else {
      await addBook(playlistId, bookId);
    }
  }

  /// Keep the system Liked list in sync with heart toggles.
  Future<void> syncLiked(String bookId, {required bool liked}) async {
    _ensureLiked();
    final idx = _playlists.indexWhere((p) => p.isLiked || p.id == likedId);
    if (idx < 0) return;
    final current = _playlists[idx];
    final has = current.contains(bookId);
    if (liked && !has) {
      _playlists[idx] = current.copyWith(
        bookIds: [...current.bookIds, bookId],
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      await _persist();
      notifyListeners();
    } else if (!liked && has) {
      _playlists[idx] = current.copyWith(
        bookIds: [
          for (final id in current.bookIds)
            if (id != bookId) id,
        ],
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      await _persist();
      notifyListeners();
    }
  }
}

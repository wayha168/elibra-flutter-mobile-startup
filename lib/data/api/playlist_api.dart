import 'package:elibra_app/core/network/api_client.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/data/models/playlist.dart';

class PlaylistApi {
  PlaylistApi._();
  static final PlaylistApi instance = PlaylistApi._();

  final _api = ApiClient.instance;

  Future<List<Playlist>> fetchPlaylists() async {
    final response = await _api.get(ApiConstants.playlists);
    final raw = _extractList(response.data);
    return [
      for (final item in raw)
        if (item is Map) Playlist.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<Playlist?> create(String name) async {
    final response = await _api.post(
      ApiConstants.playlists,
      data: {'name': name},
    );
    final map = _extractObject(response.data);
    return map == null ? null : Playlist.fromJson(map);
  }

  Future<void> rename(String id, String name) async {
    await _api.patch(ApiConstants.playlist(id), data: {'name': name});
  }

  Future<void> delete(String id) async {
    await _api.delete(ApiConstants.playlist(id));
  }

  Future<void> addBook(String playlistId, String bookId) async {
    await _api.post(
      ApiConstants.playlistBooks(playlistId),
      data: {'book_id': bookId, 'bookId': bookId},
    );
  }

  Future<void> removeBook(String playlistId, String bookId) async {
    await _api.delete(
      ApiConstants.playlistBooks(playlistId),
      data: {'book_id': bookId, 'bookId': bookId},
    );
  }
}

List<dynamic> _extractList(dynamic body) {
  if (body is List) return body;
  if (body is! Map) return const [];
  final data = body['data'];
  if (data is List) return data;
  if (data is Map && data['data'] is List) return data['data'] as List;
  if (body['playlists'] is List) return body['playlists'] as List;
  return const [];
}

Map<String, dynamic>? _extractObject(dynamic body) {
  if (body is! Map) return null;
  final data = body['data'];
  if (data is Map && (data.containsKey('id') || data.containsKey('name'))) {
    return Map<String, dynamic>.from(data);
  }
  final playlist = body['playlist'];
  if (playlist is Map) return Map<String, dynamic>.from(playlist);
  return Map<String, dynamic>.from(body);
}

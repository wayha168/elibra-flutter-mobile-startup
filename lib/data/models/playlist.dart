class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.bookIds,
    required this.updatedAtMs,
    this.isLiked = false,
  });

  final String id;
  final String name;
  final List<String> bookIds;
  final int updatedAtMs;
  final bool isLiked;

  int get bookCount => bookIds.length;

  bool contains(String bookId) => bookIds.contains(bookId);

  Playlist copyWith({String? name, List<String>? bookIds, int? updatedAtMs}) {
    return Playlist(
      id: id,
      name: name ?? this.name,
      bookIds: bookIds ?? this.bookIds,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      isLiked: isLiked,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'book_ids': bookIds,
    'updated_at_ms': updatedAtMs,
    'is_liked': isLiked,
  };

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final rawIds = json['book_ids'] ?? json['bookIds'] ?? const [];
    final ids = <String>[];
    if (rawIds is List) {
      for (final id in rawIds) {
        final s = id?.toString() ?? '';
        if (s.isNotEmpty) ids.add(s);
      }
    }
    final rawBooks = json['books'];
    if (rawBooks is List) {
      for (final book in rawBooks) {
        final id = book is Map ? book['id'] : book;
        final s = id?.toString() ?? '';
        if (s.isNotEmpty && !ids.contains(s)) ids.add(s);
      }
    }
    return Playlist(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Playlist',
      bookIds: ids,
      updatedAtMs: _toInt(json['updated_at_ms'] ?? json['updatedAtMs']),
      isLiked: json['is_liked'] == true || json['isLiked'] == true,
    );
  }
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

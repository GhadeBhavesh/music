import 'dart:convert';

class Song {
  final int id;
  final String title;
  final String artist;
  final String album;
  final String? artworkUrl;
  final String? previewUrl;
  final int durationMs;
  final String? genre;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    this.artworkUrl,
    this.previewUrl,
    this.durationMs = 30000,
    this.genre,
  });

  bool get hasPreview => previewUrl != null && previewUrl!.trim().isNotEmpty;

  /// Returns a higher-resolution artwork URL when using iTunes artwork URLs.
  String? get artworkUrlLarge {
    final url = artworkUrl;
    if (url == null || url.isEmpty) return null;
    return url
        .replaceAll('100x100bb', '600x600bb')
        .replaceAll('100x100', '600x600');
  }

  /// Preview tracks from iTunes are typically 30 seconds.
  Duration get previewDuration => const Duration(seconds: 30);

  factory Song.fromItunesJson(Map<String, dynamic> json) {
    final rawPreview = json['previewUrl'] as String?;
    final rawArtwork = (json['artworkUrl100'] ?? json['artworkUrl60']) as String?;
    return Song(
      id: (json['trackId'] as num?)?.toInt() ??
          '${json['trackName']}_${json['artistName']}'.hashCode,
      title: (json['trackName'] as String?)?.trim().isNotEmpty == true
          ? (json['trackName'] as String).trim()
          : 'Unknown Track',
      artist: (json['artistName'] as String?)?.trim().isNotEmpty == true
          ? (json['artistName'] as String).trim()
          : 'Unknown Artist',
      album: (json['collectionName'] as String?)?.trim().isNotEmpty == true
          ? (json['collectionName'] as String).trim()
          : 'Single',
      artworkUrl: rawArtwork,
      previewUrl: (rawPreview != null && rawPreview.trim().isNotEmpty)
          ? rawPreview.trim()
          : null,
      durationMs: (json['trackTimeMillis'] as num?)?.toInt() ?? 30000,
      genre: json['primaryGenreName'] as String?,
    );
  }

  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String? ?? 'Unknown Track',
      artist: json['artist'] as String? ?? 'Unknown Artist',
      album: json['album'] as String? ?? 'Single',
      artworkUrl: json['artworkUrl'] as String?,
      previewUrl: json['previewUrl'] as String?,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 30000,
      genre: json['genre'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'artworkUrl': artworkUrl,
        'previewUrl': previewUrl,
        'durationMs': durationMs,
        'genre': genre,
      };

  static String encodeList(List<Song> songs) =>
      jsonEncode(songs.map((s) => s.toJson()).toList());

  static List<Song> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(Song.fromJson)
        .toList();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Song && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Song(id: $id, title: $title, artist: $artist)';
}

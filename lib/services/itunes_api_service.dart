import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/song.dart';

class ItunesApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isRateLimited;

  const ItunesApiException(
    this.message, {
    this.statusCode,
    this.isRateLimited = false,
  });

  @override
  String toString() => message;
}

class DiscoverFeed {
  final List<Song> featured;
  final List<Song> tracks;

  const DiscoverFeed({required this.featured, required this.tracks});
}

class ItunesApiService {
  static const _baseHost = 'itunes.apple.com';
  static const _timeout = Duration(seconds: 12);

  final http.Client _client;

  ItunesApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Song>> searchSongs(String query, {int limit = 25}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final uri = Uri.https(_baseHost, '/search', {
      'term': trimmed,
      'media': 'music',
      'entity': 'song',
      'limit': '$limit',
    });

    try {
      final response = await _client.get(uri).timeout(_timeout);

      if (response.statusCode == 403 || response.statusCode == 429) {
        throw const ItunesApiException(
          'iTunes API rate limit reached (HTTP 403). Please wait a moment and retry.',
          statusCode: 403,
          isRateLimited: true,
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ItunesApiException(
          'Could not load songs (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }

      // iTunes Search API returns JSON with a `text/javascript` content type,
      // so we always decode response.body directly.
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const ItunesApiException('Unexpected response format.');
      }

      final results = decoded['results'];
      if (results is! List) return [];

      return results
          .whereType<Map<String, dynamic>>()
          .map(Song.fromItunesJson)
          .toList();
    } on ItunesApiException {
      rethrow;
    } on TimeoutException {
      throw const ItunesApiException(
        'Request timed out. Check your connection and try again.',
      );
    } on SocketException {
      throw const ItunesApiException(
        'No internet connection. Please check your network.',
      );
    } on http.ClientException {
      throw const ItunesApiException(
        'Network error while reaching iTunes. Please retry.',
      );
    } on FormatException {
      throw const ItunesApiException(
        'Received unreadable data from iTunes.',
      );
    }
  }

  /// Fetches two curated sections for the Home / Discover screen while
  /// keeping API usage minimal (2 requests per refresh).
  Future<DiscoverFeed> fetchDiscoverFeed({String? genreQuery}) async {
    final featuredQuery = genreQuery ?? 'synthwave indie electronic';
    final tracksQuery = genreQuery != null ? '$genreQuery hits' : 'acoustic chill pop';

    final results = await Future.wait([
      searchSongs(featuredQuery, limit: 12),
      searchSongs(tracksQuery, limit: 20),
    ]);

    final featured = results[0].where((s) => s.artworkUrl != null).toList();
    final tracks = results[1];

    return DiscoverFeed(
      featured: featured.isNotEmpty ? featured : results[0],
      tracks: tracks,
    );
  }
}

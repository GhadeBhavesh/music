import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music/providers/search_provider.dart';
import 'package:music/services/itunes_api_service.dart';
import 'package:music/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ItunesApiService', () {
    test('decodes JSON even when content-type is text/javascript', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'resultCount': 1,
            'results': [
              {
                'trackId': 101,
                'trackName': 'Midnight City',
                'artistName': 'M83',
                'collectionName': 'Hurry Up',
                'artworkUrl100': 'https://example.com/100x100bb.jpg',
                'previewUrl': 'https://example.com/preview.m4a',
              },
            ],
          }),
          200,
          headers: {'content-type': 'text/javascript; charset=utf-8'},
        );
      });

      final api = ItunesApiService(client: client);
      final songs = await api.searchSongs('M83');

      expect(songs.length, 1);
      expect(songs.first.id, 101);
      expect(songs.first.title, 'Midnight City');
      expect(songs.first.hasPreview, isTrue);
    });

    test('throws ItunesApiException with isRateLimited on HTTP 403', () async {
      final client = MockClient((_) async => http.Response('Forbidden', 403));
      final api = ItunesApiService(client: client);

      expect(
        () => api.searchSongs('daft punk'),
        throwsA(
          isA<ItunesApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.isRateLimited, 'isRateLimited', isTrue),
        ),
      );
    });
  });

  group('SearchProvider', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('does not call API for empty or whitespace-only input', () async {
      var callCount = 0;
      final client = MockClient((_) async {
        callCount++;
        return http.Response('{"results":[]}', 200);
      });

      final storage = await StorageService.create();
      final provider = SearchProvider(ItunesApiService(client: client), storage);

      provider.onQueryChanged('   ');
      await Future<void>.delayed(const Duration(milliseconds: 500));

      expect(callCount, 0);
      expect(provider.status, SearchStatus.idle);
      provider.dispose();
    });

    test('older out-of-order response never overwrites newer query results', () async {
      final firstCompleter = Completer<http.Response>();
      final secondCompleter = Completer<http.Response>();

      final client = MockClient((request) {
        final term = request.url.queryParameters['term'];
        if (term == 'old') return firstCompleter.future;
        return secondCompleter.future;
      });

      final storage = await StorageService.create();
      final provider = SearchProvider(ItunesApiService(client: client), storage);

      // Start first search ("old") and let it reach the HTTP call, then start "new".
      final f1 = provider.submitSearch('old');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final f2 = provider.submitSearch('new');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      // Resolve newer search FIRST
      secondCompleter.complete(
        http.Response(
          jsonEncode({
            'results': [
              {
                'trackId': 2,
                'trackName': 'New Song',
                'artistName': 'New Artist',
                'previewUrl': 'https://example.com/2.m4a',
              },
            ],
          }),
          200,
        ),
      );
      await f2;
      expect(provider.results.map((s) => s.title).toList(), ['New Song']);

      // Now resolve older search LATE
      firstCompleter.complete(
        http.Response(
          jsonEncode({
            'results': [
              {
                'trackId': 1,
                'trackName': 'Old Song',
                'artistName': 'Old Artist',
                'previewUrl': 'https://example.com/1.m4a',
              },
            ],
          }),
          200,
        ),
      );
      await f1;

      // Results must still belong to the newer query
      expect(provider.results.map((s) => s.title).toList(), ['New Song']);
      provider.dispose();
    });

    test('recent searches keep last 5, de-duplicate, and support removal', () async {
      final client = MockClient((_) async => http.Response('{"results":[]}', 200));
      final storage = await StorageService.create();
      final provider = SearchProvider(ItunesApiService(client: client), storage);

      for (final term in ['a', 'b', 'c', 'd', 'e', 'f', 'b']) {
        await provider.submitSearch(term);
      }

      expect(provider.recentSearches, ['b', 'f', 'e', 'd', 'c']);

      await provider.removeRecentSearch('e');
      expect(provider.recentSearches, ['b', 'f', 'd', 'c']);
      provider.dispose();
    });
  });
}

import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../services/itunes_api_service.dart';

enum DiscoverStatus { loading, loaded, error }

class DiscoverProvider extends ChangeNotifier {
  final ItunesApiService _api;

  DiscoverStatus _status = DiscoverStatus.loading;
  List<Song> _featured = [];
  List<Song> _tracks = [];
  String? _selectedGenre;
  String? _errorMessage;
  bool _hasLoadedOnce = false;

  static const List<String> genres = [
    'All',
    'Electronic',
    'Indie',
    'Jazz',
    'Lo-Fi',
    'Pop',
  ];

  DiscoverProvider(this._api);

  DiscoverStatus get status => _status;
  List<Song> get featured => List.unmodifiable(_featured);
  List<Song> get tracks => List.unmodifiable(_tracks);
  String get selectedGenre => _selectedGenre ?? 'All';
  String? get errorMessage => _errorMessage;

  Future<void> loadIfNeeded() async {
    if (_hasLoadedOnce && _status == DiscoverStatus.loaded) return;
    await refresh();
  }

  Future<void> selectGenre(String genre) async {
    final normalized = genre == 'All' ? null : genre;
    if (_selectedGenre == normalized) return;
    _selectedGenre = normalized;
    await refresh();
  }

  Future<void> refresh() async {
    _status = DiscoverStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final feed = await _api.fetchDiscoverFeed(genreQuery: _selectedGenre);
      _featured = feed.featured;
      _tracks = feed.tracks;
      _status = DiscoverStatus.loaded;
      _hasLoadedOnce = true;
      notifyListeners();
    } on ItunesApiException catch (e) {
      _errorMessage = e.message;
      _status = DiscoverStatus.error;
      notifyListeners();
    } catch (_) {
      _errorMessage = 'Could not load Discover feed. Pull to refresh or retry.';
      _status = DiscoverStatus.error;
      notifyListeners();
    }
  }
}

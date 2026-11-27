import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/song.dart';
import '../services/itunes_api_service.dart';
import '../services/storage_service.dart';

enum SearchStatus { idle, loading, results, empty, error }

class SearchProvider extends ChangeNotifier {
  static const Duration debounceDuration = Duration(milliseconds: 400);

  final ItunesApiService _api;
  final StorageService _storage;

  Timer? _debounce;
  int _latestRequestId = 0;

  String _query = '';
  SearchStatus _status = SearchStatus.idle;
  List<Song> _results = [];
  List<String> _recentSearches = [];
  String? _errorMessage;

  SearchProvider(this._api, this._storage) {
    _recentSearches = _storage.loadRecentSearches();
  }

  String get query => _query;
  SearchStatus get status => _status;
  List<Song> get results => List.unmodifiable(_results);
  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  String? get errorMessage => _errorMessage;

  /// Called as the user types in the search field.
  /// Debounces 400 ms and never fires an API call for empty/whitespace input.
  void onQueryChanged(String value) {
    _query = value;
    _debounce?.cancel();

    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      // Invalidate any in-flight request so it cannot overwrite idle state.
      _latestRequestId++;
      _results = [];
      _errorMessage = null;
      _status = SearchStatus.idle;
      notifyListeners();
      return;
    }

    _debounce = Timer(debounceDuration, () {
      _executeSearch(trimmed, saveToRecent: true);
    });
  }

  /// Runs a search immediately (e.g. tapping a recent search or Retry).
  Future<void> submitSearch(String value) async {
    _debounce?.cancel();
    _query = value;
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _latestRequestId++;
      _results = [];
      _errorMessage = null;
      _status = SearchStatus.idle;
      notifyListeners();
      return;
    }
    await _executeSearch(trimmed, saveToRecent: true);
  }

  Future<void> retry() async {
    final trimmed = _query.trim();
    if (trimmed.isEmpty) return;
    await _executeSearch(trimmed, saveToRecent: false);
  }

  Future<void> removeRecentSearch(String term) async {
    _recentSearches = await _storage.removeRecentSearch(term);
    notifyListeners();
  }

  Future<void> _executeSearch(
    String trimmedQuery, {
    required bool saveToRecent,
  }) async {
    final requestId = ++_latestRequestId;
    _status = SearchStatus.loading;
    _errorMessage = null;
    notifyListeners();

    if (saveToRecent) {
      _recentSearches = await _storage.addRecentSearch(trimmedQuery);
      if (requestId != _latestRequestId) return;
      notifyListeners();
    }

    try {
      final songs = await _api.searchSongs(trimmedQuery);
      // Out-of-order guard: discard if a newer query was issued.
      if (requestId != _latestRequestId) return;

      _results = songs;
      _status = songs.isEmpty ? SearchStatus.empty : SearchStatus.results;
      notifyListeners();
    } on ItunesApiException catch (e) {
      if (requestId != _latestRequestId) return;
      _errorMessage = e.message;
      _status = SearchStatus.error;
      notifyListeners();
    } catch (_) {
      if (requestId != _latestRequestId) return;
      _errorMessage = 'Something went wrong while searching. Please try again.';
      _status = SearchStatus.error;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

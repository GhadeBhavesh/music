import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';

class StorageService {
  static const _favouritesKey = 'pulse_favourites_v1';
  static const _recentSearchesKey = 'pulse_recent_searches_v1';
  static const _themeModeKey = 'pulse_theme_mode_v1';
  static const int maxRecentSearches = 5;

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // --- Favourites ---

  List<Song> loadFavourites() {
    final raw = _prefs.getString(_favouritesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return Song.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFavourites(List<Song> songs) async {
    await _prefs.setString(_favouritesKey, Song.encodeList(songs));
  }

  // --- Recent Searches ---

  List<String> loadRecentSearches() {
    return List<String>.from(_prefs.getStringList(_recentSearchesKey) ?? []);
  }

  Future<List<String>> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return loadRecentSearches();

    final current = loadRecentSearches();
    current.removeWhere(
      (item) => item.toLowerCase() == trimmed.toLowerCase(),
    );
    current.insert(0, trimmed);
    if (current.length > maxRecentSearches) {
      current.removeRange(maxRecentSearches, current.length);
    }
    await _prefs.setStringList(_recentSearchesKey, current);
    return current;
  }

  Future<List<String>> removeRecentSearch(String query) async {
    final current = loadRecentSearches();
    current.removeWhere((item) => item == query);
    await _prefs.setStringList(_recentSearchesKey, current);
    return current;
  }

  // --- Theme Mode ---

  ThemeMode loadThemeMode() {
    final raw = _prefs.getString(_themeModeKey);
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
      default:
        return ThemeMode.dark;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _prefs.setString(
      _themeModeKey,
      mode == ThemeMode.light ? 'light' : 'dark',
    );
  }
}

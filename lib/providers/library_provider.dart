import 'package:flutter/material.dart';

import '../models/song.dart';
import '../services/storage_service.dart';

class LibraryProvider extends ChangeNotifier {
  final StorageService _storage;

  List<Song> _favourites = [];
  ThemeMode _themeMode = ThemeMode.dark;

  LibraryProvider(this._storage) {
    _favourites = _storage.loadFavourites();
    _themeMode = _storage.loadThemeMode();
  }

  List<Song> get favourites => List.unmodifiable(_favourites);
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  bool isFavourite(Song song) => _favourites.any((s) => s.id == song.id);

  Future<void> toggleFavourite(Song song) async {
    final existingIndex = _favourites.indexWhere((s) => s.id == song.id);
    if (existingIndex != -1) {
      _favourites.removeAt(existingIndex);
    } else {
      _favourites.insert(0, song);
    }
    notifyListeners();
    await _storage.saveFavourites(_favourites);
  }

  Future<void> toggleThemeMode() async {
    _themeMode = _themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    notifyListeners();
    await _storage.saveThemeMode(_themeMode);
  }
}

# Pulse Music Player

A Flutter music discovery and 30-second preview player powered by the public iTunes Search API.

## Design Concept

Pulse aims for a **Nocturne Velvet & Electric Amber** mood—deep obsidian surfaces paired with warm amber accents and subtle jewel-tone auras that shift smoothly with each track. One detail I'm especially proud of is the Now Playing ambient aura ring and Hero artwork transition, which pairs tactile gesture controls (swipe artwork to skip, swipe down to dismiss) with a clean, glare-free listening experience in both dark and light modes.

## Features

- **Home / Discover**: Time-of-day greeting, genre mood chips, horizontal featured artwork carousel, vertical track list, pull-to-refresh, and shimmer loading.
- **Search**: 400 ms debounced search, whitespace/empty guard, out-of-order response protection, persisted last-5 recent searches (tap to re-run, individually removable), and distinct idle/loading/results/empty/error states.
- **Now Playing**: Hero artwork transition, rotating ambient aura ring, swipe-left/right track skipping, swipe-down dismiss, seek bar (`m:ss`), shuffle, repeat (Off / All / One), animated play/pause & heart pop, and iTunes attribution.
- **Library**: Persisted Favourites tab (tap to play list as queue) and Queue tab with drag-to-reorder, swipe-to-remove (including current track), and "Clear upcoming".
- **Mini Player**: Persistent above bottom navigation on all screens with progress line, animated play/pause, and Hero transition.

## Getting Started

```bash
flutter pub get
flutter run
```

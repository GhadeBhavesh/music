import 'dart:math';

import '../../models/song.dart';

enum RepeatMode { off, all, one }

/// Result of a queue transition such as [next], [previous], or [removeAt].
class QueueStepResult {
  /// The song that should now be active, or `null` if playback should stop.
  final Song? song;

  /// True when the current song should restart from 0:00 (e.g. Previous > 3s,
  /// or Repeat One auto-advance).
  final bool shouldRestart;

  /// True when playback reached the end of the queue and stopped.
  final bool stopped;

  const QueueStepResult({
    required this.song,
    this.shouldRestart = false,
    this.stopped = false,
  });
}

/// Pure-Dart queue & playback state machine implementing Pulse's queue rules.
///
/// Kept free of Flutter/plugin dependencies so it can be unit-tested directly.
class QueueManager {
  final Random _random;

  List<Song> _originalOrder = [];
  List<Song> _playOrder = [];
  int _currentIndex = -1;
  bool _shuffleEnabled = false;
  RepeatMode _repeatMode = RepeatMode.off;

  QueueManager({Random? random}) : _random = random ?? Random();

  List<Song> get queue => List.unmodifiable(_playOrder);
  List<Song> get originalOrder => List.unmodifiable(_originalOrder);
  int get currentIndex => _currentIndex;
  bool get shuffleEnabled => _shuffleEnabled;
  RepeatMode get repeatMode => _repeatMode;

  Song? get currentSong =>
      (_currentIndex >= 0 && _currentIndex < _playOrder.length)
          ? _playOrder[_currentIndex]
          : null;

  List<Song> get upcomingSongs =>
      (_currentIndex >= 0 && _currentIndex + 1 < _playOrder.length)
          ? List.unmodifiable(_playOrder.sublist(_currentIndex + 1))
          : const [];

  bool get isEmpty => _playOrder.isEmpty;

  /// Rule 1: Tapping a song in any list plays it and sets the queue to that
  /// list, starting at that song.
  ///
  /// If the chosen song has no preview URL, skips forward to the next playable
  /// song (or returns `null` if none in the list are playable).
  QueueStepResult setQueue(List<Song> songs, int startIndex) {
    if (songs.isEmpty) {
      clear();
      return const QueueStepResult(song: null, stopped: true);
    }

    final safeStart = startIndex.clamp(0, songs.length - 1);
    _originalOrder = List<Song>.from(songs);

    if (_shuffleEnabled) {
      final selected = _originalOrder[safeStart];
      final others = <Song>[];
      for (var i = 0; i < _originalOrder.length; i++) {
        if (i != safeStart) others.add(_originalOrder[i]);
      }
      others.shuffle(_random);
      _playOrder = [selected, ...others];
      _currentIndex = 0;
    } else {
      _playOrder = List<Song>.from(_originalOrder);
      _currentIndex = safeStart;
    }

    if (currentSong != null && currentSong!.hasPreview) {
      return QueueStepResult(song: currentSong, shouldRestart: true);
    }

    // Selected song has no preview: find next playable song.
    final playableIdx = _findNextPlayableIndex(_currentIndex + 1, wrap: true);
    if (playableIdx != null) {
      _currentIndex = playableIdx;
      return QueueStepResult(song: currentSong, shouldRestart: true);
    }

    _currentIndex = -1;
    return const QueueStepResult(song: null, stopped: true);
  }

  /// Rule 2: Previous — if more than 3 seconds have played, restart the current
  /// song; otherwise go to the previous playable song.
  QueueStepResult previous(Duration currentPosition) {
    if (currentSong == null) {
      return const QueueStepResult(song: null, stopped: true);
    }

    if (currentPosition > const Duration(seconds: 3)) {
      return QueueStepResult(song: currentSong, shouldRestart: true);
    }

    final prevIdx = _findPreviousPlayableIndex(
      _currentIndex - 1,
      wrap: _repeatMode == RepeatMode.all,
    );

    if (prevIdx != null) {
      _currentIndex = prevIdx;
      return QueueStepResult(song: currentSong, shouldRestart: true);
    }

    // At the start of the queue with Repeat != all: restart current song if playable.
    if (currentSong!.hasPreview) {
      return QueueStepResult(song: currentSong, shouldRestart: true);
    }
    return const QueueStepResult(song: null, stopped: true);
  }

  /// Rules 3 & 6:
  /// - Repeat Off: at the end of the last song, stop (do not loop).
  /// - Repeat All: wrap to the first playable song.
  /// - Repeat One: replay the current song on completion ([isAutoAdvance] == true),
  ///   but manual Next ([isAutoAdvance] == false) still moves to the next song.
  /// - Songs without a preview URL are skipped.
  QueueStepResult next({bool isAutoAdvance = false}) {
    if (currentSong == null) {
      return const QueueStepResult(song: null, stopped: true);
    }

    if (isAutoAdvance && _repeatMode == RepeatMode.one) {
      if (currentSong!.hasPreview) {
        return QueueStepResult(song: currentSong, shouldRestart: true);
      }
    }

    final nextIdx = _findNextPlayableIndex(
      _currentIndex + 1,
      wrap: _repeatMode == RepeatMode.all,
    );

    if (nextIdx != null) {
      _currentIndex = nextIdx;
      return QueueStepResult(song: currentSong, shouldRestart: true);
    }

    // Reached the end with Repeat Off (or Repeat One on manual Next).
    return const QueueStepResult(song: null, stopped: true);
  }

  /// Cycles RepeatMode: off -> all -> one -> off.
  RepeatMode cycleRepeatMode() {
    switch (_repeatMode) {
      case RepeatMode.off:
        _repeatMode = RepeatMode.all;
        break;
      case RepeatMode.all:
        _repeatMode = RepeatMode.one;
        break;
      case RepeatMode.one:
        _repeatMode = RepeatMode.off;
        break;
    }
    return _repeatMode;
  }

  void setRepeatMode(RepeatMode mode) {
    _repeatMode = mode;
  }

  /// Rule 4:
  /// - Shuffle on: current song keeps playing; remaining songs play in a random
  ///   order with no song repeated until all have played.
  /// - Shuffle off: return to the original order, continuing from current song.
  bool toggleShuffle() {
    setShuffle(!_shuffleEnabled);
    return _shuffleEnabled;
  }

  void setShuffle(bool enabled) {
    if (_shuffleEnabled == enabled) return;
    _shuffleEnabled = enabled;

    if (_playOrder.isEmpty || currentSong == null) {
      return;
    }

    final active = currentSong!;
    if (enabled) {
      final remaining = List<Song>.from(_originalOrder);
      final idxInOriginal = _findSongIndex(remaining, active);
      if (idxInOriginal != -1) {
        remaining.removeAt(idxInOriginal);
      }
      remaining.shuffle(_random);
      _playOrder = [active, ...remaining];
      _currentIndex = 0;
    } else {
      _playOrder = List<Song>.from(_originalOrder);
      final idxInOriginal = _findSongIndex(_playOrder, active);
      _currentIndex = idxInOriginal != -1 ? idxInOriginal : 0;
    }
  }

  /// Rule 5: Removing the currently playing song from the queue moves to the
  /// next playable song (or stops if none).
  ///
  /// Returns a [QueueStepResult] when the active song changed or stopped;
  /// returns `null` if a non-current song was removed and playback is unaffected.
  QueueStepResult? removeAt(int index) {
    if (index < 0 || index >= _playOrder.length) return null;

    final removed = _playOrder.removeAt(index);
    final origIdx = _findSongIndex(_originalOrder, removed);
    if (origIdx != -1) {
      _originalOrder.removeAt(origIdx);
    }

    if (_playOrder.isEmpty) {
      _currentIndex = -1;
      return const QueueStepResult(song: null, stopped: true);
    }

    if (index < _currentIndex) {
      _currentIndex--;
      return null;
    }

    if (index > _currentIndex) {
      return null;
    }

    // Removed the currently playing song.
    // _currentIndex now points to the song that was immediately after it
    // (or == _playOrder.length if it was the last song).
    final nextIdx = _findNextPlayableIndex(
      _currentIndex,
      wrap: _repeatMode == RepeatMode.all,
    );

    if (nextIdx != null) {
      _currentIndex = nextIdx;
      return QueueStepResult(song: currentSong, shouldRestart: true);
    }

    _currentIndex = -1;
    return const QueueStepResult(song: null, stopped: true);
  }

  /// Reorders an upcoming track (0-based index into [upcomingSongs]).
  void reorderUpcoming(int oldUpcomingIndex, int newUpcomingIndex) {
    if (_currentIndex < 0) return;
    final base = _currentIndex + 1;
    final upcomingCount = _playOrder.length - base;
    if (oldUpcomingIndex < 0 || oldUpcomingIndex >= upcomingCount) return;

    var target = newUpcomingIndex;
    if (oldUpcomingIndex < target) {
      target -= 1;
    }
    target = target.clamp(0, upcomingCount - 1);

    final song = _playOrder.removeAt(base + oldUpcomingIndex);
    _playOrder.insert(base + target, song);

    if (!_shuffleEnabled) {
      _originalOrder = List<Song>.from(_playOrder);
    }
  }

  /// Removes all tracks after the currently playing track.
  void clearUpcoming() {
    if (_currentIndex < 0 || _currentIndex + 1 >= _playOrder.length) return;
    final removed = _playOrder.sublist(_currentIndex + 1);
    _playOrder = _playOrder.sublist(0, _currentIndex + 1);
    for (final song in removed) {
      final idx = _findSongIndex(_originalOrder, song);
      if (idx != -1) _originalOrder.removeAt(idx);
    }
  }

  /// Appends a song to the end of the queue.
  void addToQueue(Song song) {
    _playOrder.add(song);
    _originalOrder.add(song);
  }

  /// Jumps directly to [index] in the current [_playOrder].
  QueueStepResult jumpTo(int index) {
    if (index < 0 || index >= _playOrder.length) {
      return const QueueStepResult(song: null, stopped: true);
    }
    if (!_playOrder[index].hasPreview) {
      return QueueStepResult(song: currentSong, shouldRestart: false);
    }
    _currentIndex = index;
    return QueueStepResult(song: currentSong, shouldRestart: true);
  }

  void clear() {
    _originalOrder = [];
    _playOrder = [];
    _currentIndex = -1;
  }

  int? _findNextPlayableIndex(int startFrom, {required bool wrap}) {
    if (_playOrder.isEmpty) return null;
    for (var i = startFrom; i < _playOrder.length; i++) {
      if (_playOrder[i].hasPreview) return i;
    }
    if (wrap) {
      final limit = startFrom.clamp(0, _playOrder.length);
      for (var i = 0; i < limit; i++) {
        if (_playOrder[i].hasPreview) return i;
      }
    }
    return null;
  }

  int? _findPreviousPlayableIndex(int startFrom, {required bool wrap}) {
    if (_playOrder.isEmpty) return null;
    for (var i = startFrom; i >= 0; i--) {
      if (_playOrder[i].hasPreview) return i;
    }
    if (wrap) {
      final limit = startFrom.clamp(-1, _playOrder.length - 1);
      for (var i = _playOrder.length - 1; i > limit; i--) {
        if (_playOrder[i].hasPreview) return i;
      }
    }
    return null;
  }

  int _findSongIndex(List<Song> list, Song target) {
    for (var i = 0; i < list.length; i++) {
      if (list[i].id == target.id) return i;
    }
    return -1;
  }
}

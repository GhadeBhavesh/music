import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../core/queue/queue_manager.dart';
import '../models/song.dart';

class AudioPlayerService extends ChangeNotifier {
  final AudioPlayer _player;
  final QueueManager _queueManager;

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<PlayerState>? _playerStateSub;

  Duration _position = Duration.zero;
  Duration _duration = const Duration(seconds: 30);
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _playbackError;

  /// Monotonic counter to prevent out-of-order async audio loads when the user
  /// rapidly taps Next or different songs (Rule 7).
  int _playbackGeneration = 0;

  AudioPlayerService({
    AudioPlayer? player,
    QueueManager? queueManager,
  })  : _player = player ?? AudioPlayer(),
        _queueManager = queueManager ?? QueueManager() {
    _bindPlayerStreams();
  }

  // --- Exposed State ---

  Song? get currentSong => _queueManager.currentSong;
  List<Song> get queue => _queueManager.queue;
  List<Song> get upcomingSongs => _queueManager.upcomingSongs;
  int get currentIndex => _queueManager.currentIndex;
  bool get shuffleEnabled => _queueManager.shuffleEnabled;
  RepeatMode get repeatMode => _queueManager.repeatMode;

  Duration get position => _position;
  Duration get duration => _duration;
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  String? get playbackError => _playbackError;
  bool get hasActiveSong => currentSong != null;

  double get progress {
    final totalMs = _duration.inMilliseconds;
    if (totalMs <= 0) return 0.0;
    return (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  void _bindPlayerStreams() {
    _positionSub = _player.positionStream.listen((pos) {
      if (_position == pos) return;
      _position = pos;
      notifyListeners();
    });

    _durationSub = _player.durationStream.listen((dur) {
      if (dur != null && dur > Duration.zero) {
        _duration = dur;
        notifyListeners();
      }
    });

    _playerStateSub = _player.playerStateStream.listen((state) {
      final playingNow = state.playing &&
          state.processingState != ProcessingState.completed;
      final loadingNow = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;

      if (_isPlaying != playingNow || _isLoading != loadingNow) {
        _isPlaying = playingNow;
        _isLoading = loadingNow;
        notifyListeners();
      }

      if (state.processingState == ProcessingState.completed) {
        _handleTrackCompleted();
      }
    });
  }

  Future<void> _handleTrackCompleted() async {
    final step = _queueManager.next(isAutoAdvance: true);
    await _applyStepResult(step);
  }

  /// Rule 1: Tap a song in any list -> sets queue to that list starting there.
  Future<void> playFromList(List<Song> songs, int startIndex) async {
    if (startIndex < 0 || startIndex >= songs.length) return;
    if (!songs[startIndex].hasPreview) return;

    final step = _queueManager.setQueue(songs, startIndex);
    await _applyStepResult(step);
  }

  Future<void> togglePlayPause() async {
    if (currentSong == null) return;
    if (_isPlaying) {
      await _player.pause();
    } else {
      if (_player.processingState == ProcessingState.completed ||
          _player.processingState == ProcessingState.idle) {
        await _loadAndPlay(currentSong!);
      } else {
        await _player.play();
      }
    }
  }

  Future<void> play() async {
    if (currentSong == null) return;
    if (_player.processingState == ProcessingState.idle) {
      await _loadAndPlay(currentSong!);
    } else {
      await _player.play();
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> seek(Duration target) async {
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > _duration ? _duration : target);
    _position = clamped;
    notifyListeners();
    await _player.seek(clamped);
  }

  /// Rule 2: Previous (>3s restarts current song; <=3s goes to previous).
  Future<void> previous() async {
    final step = _queueManager.previous(_position);
    await _applyStepResult(step);
  }

  /// Rule 3 & 6: Next (skips songs without preview URL).
  Future<void> next() async {
    final step = _queueManager.next(isAutoAdvance: false);
    await _applyStepResult(step);
  }

  void toggleShuffle() {
    _queueManager.toggleShuffle();
    notifyListeners();
  }

  void cycleRepeatMode() {
    _queueManager.cycleRepeatMode();
    notifyListeners();
  }

  /// Rule 5: Removing currently playing song moves to next (or stops if none).
  Future<void> removeFromQueue(int index) async {
    final step = _queueManager.removeAt(index);
    if (step != null) {
      await _applyStepResult(step);
    } else {
      notifyListeners();
    }
  }

  void reorderUpcoming(int oldIndex, int newIndex) {
    _queueManager.reorderUpcoming(oldIndex, newIndex);
    notifyListeners();
  }

  void clearUpcoming() {
    _queueManager.clearUpcoming();
    notifyListeners();
  }

  void addToQueue(Song song) {
    _queueManager.addToQueue(song);
    notifyListeners();
  }

  Future<void> jumpToQueueIndex(int index) async {
    final step = _queueManager.jumpTo(index);
    await _applyStepResult(step);
  }

  Future<void> _applyStepResult(QueueStepResult step) async {
    if (step.stopped || step.song == null) {
      _playbackGeneration++;
      _isPlaying = false;
      _isLoading = false;
      _position = Duration.zero;
      notifyListeners();
      await _player.stop();
      return;
    }

    if (step.shouldRestart) {
      await _loadAndPlay(step.song!);
    } else {
      notifyListeners();
    }
  }

  Future<void> _loadAndPlay(Song song) async {
    final url = song.previewUrl;
    if (url == null || url.isEmpty) {
      await next();
      return;
    }

    final gen = ++_playbackGeneration;
    _playbackError = null;
    _position = Duration.zero;
    _duration = const Duration(seconds: 30);
    _isLoading = true;
    _isPlaying = true;
    notifyListeners();

    try {
      await _player.stop();
      if (gen != _playbackGeneration) return;

      final loadedDuration = await _player.setUrl(url);
      if (gen != _playbackGeneration) return;

      if (loadedDuration != null && loadedDuration > Duration.zero) {
        _duration = loadedDuration;
      }
      _isLoading = false;
      notifyListeners();

      await _player.play();
    } catch (_) {
      if (gen != _playbackGeneration) return;
      _isLoading = false;
      _isPlaying = false;
      _playbackError = 'Unable to play preview for "${song.title}".';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playerStateSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}

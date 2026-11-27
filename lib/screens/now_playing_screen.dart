import 'dart:math' as math;

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:provider/provider.dart';

import '../core/queue/queue_manager.dart';
import '../models/song.dart';
import '../providers/library_provider.dart';
import '../services/audio_player_service.dart';
import '../theme/pulse_theme.dart';
import '../utils/time_format.dart';
import '../widgets/animated_heart_button.dart';
import '../widgets/artwork_image.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) =>
            const NowPlayingScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.15),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _playPauseController;
  late final AnimationController _pulseRingController;
  double _dragOffsetY = 0;

  @override
  void initState() {
    super.initState();
    _playPauseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _pulseRingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void dispose() {
    _playPauseController.dispose();
    _pulseRingController.dispose();
    super.dispose();
  }

  void _syncAnimations(bool isPlaying) {
    if (isPlaying) {
      if (_playPauseController.status != AnimationStatus.completed &&
          _playPauseController.status != AnimationStatus.forward) {
        _playPauseController.forward();
      }
      if (!_pulseRingController.isAnimating) {
        _pulseRingController.repeat();
      }
    } else {
      if (_playPauseController.status != AnimationStatus.dismissed &&
          _playPauseController.status != AnimationStatus.reverse) {
        _playPauseController.reverse();
      }
      if (_pulseRingController.isAnimating) {
        _pulseRingController.stop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final np = context
        .select<
          AudioPlayerService,
          ({
            Song? song,
            bool isPlaying,
            bool isLoading,
            bool shuffleEnabled,
            RepeatMode repeatMode,
            String? playbackError,
          })
        >(
          (a) => (
            song: a.currentSong,
            isPlaying: a.isPlaying,
            isLoading: a.isLoading,
            shuffleEnabled: a.shuffleEnabled,
            repeatMode: a.repeatMode,
            playbackError: a.playbackError,
          ),
        );
    final song = np.song;
    final isFav =
        song != null &&
        context.select<LibraryProvider, bool>((lib) => lib.isFavourite(song));

    if (song == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
      return const SizedBox.shrink();
    }

    _syncAnimations(np.isPlaying);

    final theme = Theme.of(context);
    final aura = PulseColors.auraForSong(song, theme.brightness);
    final bgTop = Color.lerp(theme.scaffoldBackgroundColor, aura, 0.85) ?? aura;

    return GestureDetector(
      onVerticalDragUpdate: (details) {
        if (details.delta.dy > 0 || _dragOffsetY > 0) {
          setState(() {
            _dragOffsetY = (_dragOffsetY + details.delta.dy).clamp(0.0, 260.0);
          });
        }
      },
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (_dragOffsetY > 110 || velocity > 550) {
          Navigator.of(context).pop();
        } else {
          setState(() => _dragOffsetY = 0);
        }
      },
      child: Transform.translate(
        offset: Offset(0, _dragOffsetY),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [bgTop, theme.scaffoldBackgroundColor],
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide =
                      constraints.maxWidth > 620 ||
                      constraints.maxWidth > constraints.maxHeight;

                  return Column(
                    children: [
                      _TopBar(
                        song: song,
                        isFavourite: isFav,
                        onClose: () => Navigator.of(context).pop(),
                        onToggleFavourite: () => context
                            .read<LibraryProvider>()
                            .toggleFavourite(song),
                      ),
                      Expanded(
                        child: isWide
                            ? _buildWideBody(
                                context,
                                song,
                                isPlaying: np.isPlaying,
                                isLoading: np.isLoading,
                                shuffleEnabled: np.shuffleEnabled,
                                repeatMode: np.repeatMode,
                              )
                            : _buildPortraitBody(
                                context,
                                song,
                                constraints,
                                isPlaying: np.isPlaying,
                                isLoading: np.isLoading,
                                shuffleEnabled: np.shuffleEnabled,
                                repeatMode: np.repeatMode,
                                playbackError: np.playbackError,
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: PulseSpacing.sm,
                          left: PulseSpacing.md,
                          right: PulseSpacing.md,
                        ),
                        child: Text(
                          'Previews provided courtesy of iTunes',
                          style: theme.textTheme.labelSmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPortraitBody(
    BuildContext context,
    Song song,
    BoxConstraints constraints, {
    required bool isPlaying,
    required bool isLoading,
    required bool shuffleEnabled,
    required RepeatMode repeatMode,
    required String? playbackError,
  }) {
    final audio = context.read<AudioPlayerService>();
    final artworkSize = math
        .min(constraints.maxWidth - 64, constraints.maxHeight * 0.42)
        .clamp(140.0, 330.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.lg),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight - 100),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(height: PulseSpacing.xs),
            _SwipeableArtwork(
              song: song,
              size: artworkSize,
              isPlaying: isPlaying,
              rotationController: _pulseRingController,
              onSwipeNext: audio.next,
              onSwipePrevious: audio.previous,
            ),
            const SizedBox(height: PulseSpacing.lg),
            _TrackMetadata(song: song),
            const SizedBox(height: PulseSpacing.md),
            const _SeekSection(),
            const SizedBox(height: PulseSpacing.sm),
            _TransportControls(
              isPlaying: isPlaying,
              isLoading: isLoading,
              shuffleEnabled: shuffleEnabled,
              repeatMode: repeatMode,
              playPauseController: _playPauseController,
            ),
            if (playbackError != null) ...[
              const SizedBox(height: PulseSpacing.sm),
              Text(
                playbackError,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: PulseSpacing.md),
          ],
        ),
      ),
    );
  }

  Widget _buildWideBody(
    BuildContext context,
    Song song, {
    required bool isPlaying,
    required bool isLoading,
    required bool shuffleEnabled,
    required RepeatMode repeatMode,
  }) {
    final audio = context.read<AudioPlayerService>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = math
                      .min(box.maxWidth, box.maxHeight)
                      .clamp(140.0, 280.0);
                  return _SwipeableArtwork(
                    song: song,
                    size: size,
                    isPlaying: isPlaying,
                    rotationController: _pulseRingController,
                    onSwipeNext: audio.next,
                    onSwipePrevious: audio.previous,
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: PulseSpacing.lg),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _TrackMetadata(song: song),
                  const SizedBox(height: PulseSpacing.md),
                  const _SeekSection(),
                  const SizedBox(height: PulseSpacing.sm),
                  _TransportControls(
                    isPlaying: isPlaying,
                    isLoading: isLoading,
                    shuffleEnabled: shuffleEnabled,
                    repeatMode: repeatMode,
                    playPauseController: _playPauseController,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final Song song;
  final bool isFavourite;
  final VoidCallback onClose;
  final VoidCallback onToggleFavourite;

  const _TopBar({
    required this.song,
    required this.isFavourite,
    required this.onClose,
    required this.onToggleFavourite,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: PulseSpacing.sm,
        vertical: PulseSpacing.xs,
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Dismiss Now Playing',
            child: SizedBox(
              width: 48,
              height: 48,
              child: IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'PLAYING FROM ALBUM',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  song.album,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          AnimatedHeartButton(
            isFavourite: isFavourite,
            onPressed: onToggleFavourite,
          ),
        ],
      ),
    );
  }
}

class _SwipeableArtwork extends StatelessWidget {
  final Song song;
  final double size;
  final bool isPlaying;
  final AnimationController rotationController;
  final VoidCallback onSwipeNext;
  final VoidCallback onSwipePrevious;

  const _SwipeableArtwork({
    required this.song,
    required this.size,
    required this.isPlaying,
    required this.rotationController,
    required this.onSwipeNext,
    required this.onSwipePrevious,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -300) {
          onSwipeNext();
        } else if (v > 300) {
          onSwipePrevious();
        }
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: RotationTransition(
              turns: rotationController,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                width: size + 24,
                height: size + 24,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: SweepGradient(
                    colors: [
                      scheme.primary.withValues(alpha: isPlaying ? 0.50 : 0.18),
                      scheme.secondary.withValues(
                        alpha: isPlaying ? 0.45 : 0.12,
                      ),
                      Colors.transparent,
                      scheme.primary.withValues(alpha: isPlaying ? 0.50 : 0.18),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: ArtworkImage(
                  url: song.artworkUrlLarge ?? song.artworkUrl,
                  size: size,
                  borderRadius: BorderRadius.circular(22),
                  heroTag: 'now_playing_artwork_${song.id}',
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.graphic_eq_rounded,
                        size: 14,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '30s PREVIEW',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrackMetadata extends StatelessWidget {
  final Song song;

  const _TrackMetadata({required this.song});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: [
        Text(
          song.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 22),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                song.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.verified_rounded, size: 16, color: scheme.primary),
          ],
        ),
      ],
    );
  }
}

class _SeekSection extends StatelessWidget {
  const _SeekSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final timing = context
        .select<AudioPlayerService, ({Duration position, Duration duration})>(
          (a) => (position: a.position, duration: a.duration),
        );
    final totalMs = timing.duration.inMilliseconds.clamp(1, 600000);
    final posMs = timing.position.inMilliseconds.clamp(0, totalMs);

    final timerStyle = theme.textTheme.bodySmall?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Column(
      children: [
        Semantics(
          slider: true,
          label: 'Playback seek bar',
          value:
              '${formatMinutesSeconds(timing.position)} of ${formatMinutesSeconds(timing.duration)}',
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            ),
            child: Slider(
              value: posMs.toDouble(),
              min: 0,
              max: totalMs.toDouble(),
              activeColor: scheme.primary,
              inactiveColor: scheme.onSurface.withValues(alpha: 0.16),
              onChanged: (value) {
                context.read<AudioPlayerService>().seek(
                  Duration(milliseconds: value.round()),
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatMinutesSeconds(timing.position), style: timerStyle),
              Text(formatMinutesSeconds(timing.duration), style: timerStyle),
            ],
          ),
        ),
      ],
    );
  }
}

class _TransportControls extends StatelessWidget {
  final bool isPlaying;
  final bool isLoading;
  final bool shuffleEnabled;
  final RepeatMode repeatMode;
  final AnimationController playPauseController;

  const _TransportControls({
    required this.isPlaying,
    required this.isLoading,
    required this.shuffleEnabled,
    required this.repeatMode,
    required this.playPauseController,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final audio = context.read<AudioPlayerService>();
    final repeat = repeatMode;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          button: true,
          label: shuffleEnabled ? 'Shuffle on' : 'Shuffle off',
          child: SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              onPressed: audio.toggleShuffle,
              icon: Icon(
                Icons.shuffle_rounded,
                color: shuffleEnabled
                    ? scheme.primary
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'Previous song',
          child: SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              onPressed: audio.previous,
              icon: const Icon(Icons.skip_previous_rounded, size: 32),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: isPlaying ? 'Pause' : 'Play',
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: scheme.primaryContainer.withValues(alpha: 0.45),
                  blurRadius: 24,
                ),
              ],
            ),
            child: FilledButton(
              onPressed: audio.togglePlayPause,
              style: FilledButton.styleFrom(
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
              ),
              child: isLoading
                  ? SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: scheme.onPrimaryContainer,
                      ),
                    )
                  : AnimatedIcon(
                      icon: AnimatedIcons.play_pause,
                      progress: playPauseController,
                      size: 34,
                    ),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'Next song',
          child: SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              onPressed: audio.next,
              icon: const Icon(Icons.skip_next_rounded, size: 32),
            ),
          ),
        ),
        Semantics(
          button: true,
          label: 'Repeat mode: ${repeat.name}',
          child: SizedBox(
            width: 48,
            height: 48,
            child: IconButton(
              onPressed: audio.cycleRepeatMode,
              icon: Icon(
                repeat == RepeatMode.one
                    ? Icons.repeat_one_rounded
                    : Icons.repeat_rounded,
                color: repeat == RepeatMode.off
                    ? scheme.onSurfaceVariant
                    : scheme.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

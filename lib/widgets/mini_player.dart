import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../screens/now_playing_screen.dart';
import '../services/audio_player_service.dart';
import '../theme/pulse_theme.dart';
import 'artwork_image.dart';

class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _playPauseController;

  @override
  void initState() {
    super.initState();
    _playPauseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _playPauseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context
        .select<
          AudioPlayerService,
          ({Song? song, bool isPlaying, bool isLoading})
        >(
          (a) => (
            song: a.currentSong,
            isPlaying: a.isPlaying,
            isLoading: a.isLoading,
          ),
        );
    final song = state.song;
    if (song == null) return const SizedBox.shrink();

    if (state.isPlaying) {
      if (_playPauseController.status != AnimationStatus.completed &&
          _playPauseController.status != AnimationStatus.forward) {
        _playPauseController.forward();
      }
    } else {
      if (_playPauseController.status != AnimationStatus.dismissed &&
          _playPauseController.status != AnimationStatus.reverse) {
        _playPauseController.reverse();
      }
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final aura = PulseColors.auraForSong(song, theme.brightness);
    final bg = Color.lerp(scheme.surface, aura, 0.35) ?? scheme.surface;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PulseSpacing.sm,
        0,
        PulseSpacing.sm,
        PulseSpacing.sm,
      ),
      child: Semantics(
        button: true,
        label: 'Now playing: ${song.title} by ${song.artist}. Tap to open.',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => NowPlayingScreen.open(context),
            borderRadius: BorderRadius.circular(18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOut,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: scheme.outline.withValues(alpha: 0.45),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          ArtworkImage(
                            url: song.artworkUrlLarge ?? song.artworkUrl,
                            size: 44,
                            borderRadius: BorderRadius.circular(12),
                            heroTag: 'now_playing_artwork_${song.id}',
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: state.isPlaying ? 'Pause' : 'Play',
                            child: SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: scheme.primaryContainer,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: scheme.primaryContainer
                                            .withValues(alpha: 0.35),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    onPressed: () => context
                                        .read<AudioPlayerService>()
                                        .togglePlayPause(),
                                    icon: state.isLoading
                                        ? SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: scheme.onPrimaryContainer,
                                            ),
                                          )
                                        : AnimatedIcon(
                                            icon: AnimatedIcons.play_pause,
                                            progress: _playPauseController,
                                            color: scheme.onPrimaryContainer,
                                            size: 22,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Selector<AudioPlayerService, double>(
                      selector: (_, a) => a.progress,
                      builder: (_, progress, _) => LinearProgressIndicator(
                        value: progress,
                        minHeight: 2.5,
                        backgroundColor: scheme.onSurface.withValues(
                          alpha: 0.10,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

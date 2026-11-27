import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/library_provider.dart';
import '../services/audio_player_service.dart';
import '../theme/pulse_theme.dart';
import 'animated_heart_button.dart';
import 'artwork_image.dart';
import 'equalizer_bars.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;
  final Widget? trailingExtra;
  final bool showQueueAction;

  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.trailingExtra,
    this.showQueueAction = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final playback = context
        .select<AudioPlayerService, ({bool isCurrent, bool isPlaying})>((a) {
          final current = a.currentSong?.id == song.id;
          return (isCurrent: current, isPlaying: current && a.isPlaying);
        });
    final isFav = context.select<LibraryProvider, bool>(
      (lib) => lib.isFavourite(song),
    );

    final isCurrent = playback.isCurrent;
    final enabled = song.hasPreview;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        enabled: enabled,
        label: enabled
            ? '${song.title} by ${song.artist}'
            : '${song.title} by ${song.artist}, Preview unavailable',
        child: Material(
          color: isCurrent
              ? scheme.primaryContainer.withValues(alpha: 0.14)
              : scheme.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: enabled ? onTap : null,
            onLongPress: enabled && showQueueAction
                ? () => _showOptionsSheet(context, isFav)
                : null,
            borderRadius: BorderRadius.circular(16),
            child: Opacity(
              opacity: enabled ? 1.0 : 0.48,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 68),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          ArtworkImage(
                            url: song.artworkUrl,
                            size: 52,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          if (isCurrent)
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: EqualizerBars(
                                  isPlaying: playback.isPlaying,
                                  color: scheme.primary,
                                  size: 20,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    song.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: isCurrent
                                              ? scheme.primary
                                              : scheme.onSurface,
                                        ),
                                  ),
                                ),
                                if (isCurrent) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.primaryContainer.withValues(
                                        alpha: 0.22,
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'NOW',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            fontSize: 9,
                                            color: scheme.primary,
                                          ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                            if (!enabled) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Preview unavailable',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      AnimatedHeartButton(
                        isFavourite: isFav,
                        onPressed: () => context
                            .read<LibraryProvider>()
                            .toggleFavourite(song),
                      ),
                      ?trailingExtra,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showOptionsSheet(BuildContext context, bool isFav) {
    final audio = context.read<AudioPlayerService>();
    final library = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: PulseSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: ArtworkImage(url: song.artworkUrl, size: 44),
                title: Text(
                  song.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  song.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.queue_music_rounded),
                title: const Text('Add to queue'),
                onTap: () {
                  audio.addToQueue(song);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added "${song.title}" to queue')),
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  isFav
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                title: Text(
                  isFav ? 'Remove from favourites' : 'Save to favourites',
                ),
                onTap: () {
                  library.toggleFavourite(song);
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

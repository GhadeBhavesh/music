import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/library_provider.dart';
import '../services/audio_player_service.dart';
import '../theme/pulse_theme.dart';
import '../widgets/animated_heart_button.dart';
import '../widgets/artwork_image.dart';
import '../widgets/equalizer_bars.dart';
import '../widgets/song_tile.dart';

class LibraryScreen extends StatelessWidget {
  final VoidCallback? onExploreTap;

  const LibraryScreen({super.key, this.onExploreTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final library = context.watch<LibraryProvider>();
    final isDark = theme.brightness == Brightness.dark;
    final favCount = library.favourites.length;

    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              PulseSpacing.md,
              PulseSpacing.sm,
              PulseSpacing.md,
              PulseSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Your Library',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$favCount ${favCount == 1 ? 'item' : 'items'}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Saved favourites & active play queue',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.md),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: isDark
                    ? PulseColors.darkSurfaceLowest
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: TabBar(
                indicator: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primaryContainer.withValues(alpha: 0.28),
                      blurRadius: 14,
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: scheme.onPrimaryContainer,
                unselectedLabelColor: scheme.onSurfaceVariant,
                labelStyle: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                padding: const EdgeInsets.all(4),
                tabs: const [
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.favorite_rounded, size: 17),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Favourites',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.queue_music_rounded, size: 17),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Queue',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: PulseSpacing.sm),
          Expanded(
            child: TabBarView(
              children: [
                _FavouritesTab(onExploreTap: onExploreTap),
                const _QueueTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FavouritesTab extends StatelessWidget {
  final VoidCallback? onExploreTap;

  const _FavouritesTab({this.onExploreTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final library = context.watch<LibraryProvider>();
    final favourites = library.favourites;

    if (favourites.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(
          PulseSpacing.md,
          PulseSpacing.md,
          PulseSpacing.md,
          96,
        ),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: PulseSpacing.lg,
              vertical: PulseSpacing.xl,
            ),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? PulseColors.darkSurfaceLow
                  : scheme.surface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.24),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 96,
                  height: 96,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: scheme.primaryContainer.withValues(
                              alpha: 0.22,
                            ),
                            width: 1.5,
                          ),
                        ),
                      ),
                      Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: scheme.secondary.withValues(alpha: 0.22),
                            width: 1,
                          ),
                        ),
                      ),
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: scheme.surfaceContainerHighest,
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primaryContainer.withValues(
                                alpha: 0.32,
                              ),
                              blurRadius: 24,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.favorite_rounded,
                          size: 28,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: PulseSpacing.md),
                Text(
                  'No favourites yet',
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap the heart icon on any song to curate your personal archive.',
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                if (onExploreTap != null) ...[
                  const SizedBox(height: PulseSpacing.lg),
                  FilledButton.icon(
                    onPressed: onExploreTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.graphic_eq_rounded, size: 18),
                    label: const Text('Explore Trending Tracks'),
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        PulseSpacing.md,
        PulseSpacing.xs,
        PulseSpacing.md,
        96,
      ),
      itemCount: favourites.length,
      itemBuilder: (context, index) {
        final song = favourites[index];
        return SongTile(
          song: song,
          onTap: () => context.read<AudioPlayerService>().playFromList(
            favourites,
            index,
          ),
        );
      },
    );
  }
}

class _QueueTab extends StatelessWidget {
  const _QueueTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final audio = context.watch<AudioPlayerService>();
    final library = context.watch<LibraryProvider>();
    final current = audio.currentSong;
    final upcoming = audio.upcomingSongs;

    if (current == null && upcoming.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(PulseSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.queue_music_rounded, size: 48, color: scheme.primary),
              const SizedBox(height: PulseSpacing.md),
              Text(
                'Your queue is empty',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Play a song from Discover or Search to start listening.',
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        if (current != null) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                PulseSpacing.md,
                PulseSpacing.sm,
                PulseSpacing.md,
                PulseSpacing.xs,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: scheme.primaryContainer.withValues(
                                alpha: 0.8,
                              ),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'ACTIVE PLAYHEAD',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Text('30s Preview', style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.md),
              child: Dismissible(
                key: ValueKey(
                  'queue_current_${current.id}_${audio.currentIndex}',
                ),
                direction: DismissDirection.endToStart,
                background: _SwipeRemoveBackground(),
                onDismissed: (_) => audio.removeFromQueue(audio.currentIndex),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: scheme.primaryContainer.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      InkWell(
                        onTap: audio.togglePlayPause,
                        borderRadius: BorderRadius.circular(12),
                        child: Row(
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                ArtworkImage(
                                  url:
                                      current.artworkUrlLarge ??
                                      current.artworkUrl,
                                  size: 60,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: EqualizerBars(
                                      isPlaying: audio.isPlaying,
                                      color: scheme.primary,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    current.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: scheme.primary,
                                    ),
                                  ),
                                  Text(
                                    current.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    current.album,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: scheme.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AnimatedHeartButton(
                              isFavourite: library.isFavourite(current),
                              onPressed: () => library.toggleFavourite(current),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              PulseSpacing.md,
              PulseSpacing.lg,
              PulseSpacing.md,
              PulseSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Up Next (${upcoming.length})',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                if (upcoming.isNotEmpty)
                  TextButton(
                    onPressed: audio.clearUpcoming,
                    child: const Text('Clear upcoming'),
                  ),
              ],
            ),
          ),
        ),
        if (upcoming.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: PulseSpacing.md,
                vertical: PulseSpacing.lg,
              ),
              child: Text(
                'No upcoming tracks in queue.',
                style: theme.textTheme.bodySmall,
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              PulseSpacing.md,
              0,
              PulseSpacing.md,
              96,
            ),
            sliver: SliverReorderableList(
              itemCount: upcoming.length,
              onReorderItem: (oldIndex, newIndex) => audio.reorderUpcoming(
                oldIndex,
                newIndex > oldIndex ? newIndex + 1 : newIndex,
              ),
              itemBuilder: (context, index) {
                final song = upcoming[index];
                final queueIdx = audio.currentIndex + 1 + index;
                return Dismissible(
                  key: ValueKey('queue_up_${song.id}_$queueIdx'),
                  direction: DismissDirection.endToStart,
                  background: _SwipeRemoveBackground(),
                  onDismissed: (_) => audio.removeFromQueue(queueIdx),
                  child: _QueueRow(
                    song: song,
                    isCurrent: false,
                    isPlaying: false,
                    onTap: song.hasPreview
                        ? () => audio.jumpToQueueIndex(queueIdx)
                        : null,
                    dragHandle: ReorderableDragStartListener(
                      index: index,
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(Icons.drag_handle_rounded),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _QueueRow extends StatelessWidget {
  final Song song;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback? onTap;
  final Widget? dragHandle;

  const _QueueRow({
    required this.song,
    required this.isCurrent,
    required this.isPlaying,
    this.onTap,
    this.dragHandle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = song.hasPreview;

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: isCurrent
            ? scheme.primaryContainer.withValues(alpha: 0.14)
            : scheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Opacity(
            opacity: enabled ? 1.0 : 0.48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      ArtworkImage(
                        url: song.artworkUrl,
                        size: 48,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      if (isCurrent)
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: EqualizerBars(
                              isPlaying: isPlaying,
                              color: scheme.primary,
                              size: 18,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: isCurrent
                                ? scheme.primary
                                : scheme.onSurface,
                          ),
                        ),
                        Text(
                          enabled ? song.artist : 'Preview unavailable',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  ?dragHandle,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeRemoveBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      alignment: Alignment.centerRight,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.only(right: PulseSpacing.md),
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
    );
  }
}

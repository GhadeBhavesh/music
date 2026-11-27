import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/search_provider.dart';
import '../services/audio_player_service.dart';
import '../theme/pulse_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/equalizer_bars.dart';
import '../widgets/shimmer_box.dart';
import '../widgets/song_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final initial = context.read<SearchProvider>().query;
    _controller = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _runRecentSearch(String term) {
    _controller.text = term;
    _controller.selection = TextSelection.collapsed(offset: term.length);
    context.read<SearchProvider>().submitSearch(term);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final search = context.watch<SearchProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            PulseSpacing.md,
            PulseSpacing.sm,
            PulseSpacing.md,
            PulseSpacing.sm,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: scheme.primaryContainer.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _controller,
              onChanged: search.onQueryChanged,
              onSubmitted: search.submitSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Songs, artists, or albums...',
                prefixIcon: Icon(Icons.search_rounded, color: scheme.primary),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _controller.clear();
                          search.onQueryChanged('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: scheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: scheme.primaryContainer.withValues(alpha: 0.45),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: scheme.primaryContainer.withValues(alpha: 0.35),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: scheme.primary, width: 1.5),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: _buildBody(context, search)),
      ],
    );
  }

  Widget _buildBody(BuildContext context, SearchProvider search) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    switch (search.status) {
      case SearchStatus.idle:
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            PulseSpacing.md,
            PulseSpacing.sm,
            PulseSpacing.md,
            96,
          ),
          children: [
            if (search.recentSearches.isNotEmpty) ...[
              Text('Recent searches', style: theme.textTheme.titleLarge),
              const SizedBox(height: PulseSpacing.sm),
              ...search.recentSearches.map(
                (term) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(
                    Icons.history_rounded,
                    color: scheme.onSurfaceVariant,
                  ),
                  title: Text(
                    term,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: SizedBox(
                    width: 48,
                    height: 48,
                    child: IconButton(
                      tooltip: 'Remove "$term"',
                      onPressed: () => search.removeRecentSearch(term),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ),
                  onTap: () => _runRecentSearch(term),
                ),
              ),
              const SizedBox(height: PulseSpacing.lg),
            ],
            Container(
              padding: const EdgeInsets.all(PulseSpacing.lg),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: scheme.outline.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.graphic_eq_rounded,
                    size: 40,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: PulseSpacing.sm),
                  Text(
                    'Find your next favourite preview',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Search any artist, song, or vibe from the iTunes catalog.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        );

      case SearchStatus.loading:
        return ListView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: PulseSpacing.md,
            vertical: PulseSpacing.sm,
          ),
          itemCount: 8,
          itemBuilder: (_, _) => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                ShimmerBox(width: 52, height: 52),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 190, height: 14),
                      SizedBox(height: 6),
                      ShimmerBox(width: 120, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

      case SearchStatus.empty:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(PulseSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 48,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: PulseSpacing.md),
                Text(
                  'No songs found for "${search.query.trim()}"',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Try a different track title or artist name.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );

      case SearchStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(PulseSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: scheme.error,
                ),
                const SizedBox(height: PulseSpacing.md),
                Text(
                  search.errorMessage ?? 'Search failed.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: PulseSpacing.md),
                FilledButton.icon(
                  onPressed: search.retry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        );

      case SearchStatus.results:
        final results = search.results;
        final topResult = results.firstWhere(
          (s) => s.hasPreview,
          orElse: () => results.first,
        );
        final topIndex = results.indexOf(topResult);

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  PulseSpacing.md,
                  PulseSpacing.xs,
                  PulseSpacing.md,
                  PulseSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'TOP RESULT',
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                        Text(
                          'Best Match',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Selector<
                      AudioPlayerService,
                      ({int? songId, bool isPlaying})
                    >(
                      selector: (_, a) =>
                          (songId: a.currentSong?.id, isPlaying: a.isPlaying),
                      builder: (context, playback, _) => _TopResultCard(
                        song: topResult,
                        isCurrent: playback.songId == topResult.id,
                        isPlaying:
                            playback.songId == topResult.id &&
                            playback.isPlaying,
                        onTap: topResult.hasPreview
                            ? () => context
                                  .read<AudioPlayerService>()
                                  .playFromList(results, topIndex)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  PulseSpacing.md,
                  0,
                  PulseSpacing.md,
                  PulseSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Songs', style: theme.textTheme.titleLarge),
                    Text(
                      '${results.length} results',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.md),
              sliver: SliverList.builder(
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final song = results[index];
                  return SongTile(
                    song: song,
                    onTap: () => context
                        .read<AudioPlayerService>()
                        .playFromList(results, index),
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        );
    }
  }
}

class _TopResultCard extends StatelessWidget {
  final Song song;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback? onTap;

  const _TopResultCard({
    required this.song,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outline.withValues(alpha: 0.35)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.surface,
                scheme.primaryContainer.withValues(alpha: 0.08),
              ],
            ),
          ),
          child: Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  ArtworkImage(
                    url: song.artworkUrlLarge ?? song.artworkUrl,
                    size: 64,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  if (isCurrent)
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: EqualizerBars(
                          isPlaying: isPlaying,
                          color: scheme.primary,
                          size: 22,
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
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      song.hasPreview ? '30s Preview' : 'Preview unavailable',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: song.hasPreview
                      ? scheme.primaryContainer
                      : scheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                  boxShadow: song.hasPreview
                      ? [
                          BoxShadow(
                            color: scheme.primaryContainer.withValues(
                              alpha: 0.4,
                            ),
                            blurRadius: 14,
                          ),
                        ]
                      : null,
                ),
                child: Icon(
                  isCurrent && isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: song.hasPreview
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

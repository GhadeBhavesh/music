import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../providers/discover_provider.dart';
import '../services/audio_player_service.dart';
import '../theme/pulse_theme.dart';
import '../widgets/artwork_image.dart';
import '../widgets/equalizer_bars.dart';
import '../widgets/shimmer_box.dart';
import '../widgets/song_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DiscoverProvider>().loadIfNeeded();
      }
    });
  }

  String _greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _vibeForHour(int hour, String genre) {
    if (genre != 'All') return '$genre Mix • Curated Previews';
    if (hour < 12) return 'Morning Clarity • Acoustic & Indie';
    if (hour < 17) return 'Afternoon Flow • Electronic & Pop';
    return 'Late Night Focus • Acoustic & Ambient';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final discover = context.watch<DiscoverProvider>();
    final playback = context.select<AudioPlayerService,
        ({int? songId, bool isPlaying})>(
      (a) => (songId: a.currentSong?.id, isPlaying: a.isPlaying),
    );
    final hour = DateTime.now().hour;
    final greeting = _greetingForHour(hour);
    final vibe = _vibeForHour(hour, discover.selectedGenre);

    return RefreshIndicator(
      color: scheme.primary,
      onRefresh: discover.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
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
                      Expanded(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                greeting,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.headlineMedium,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: scheme.primaryContainer.withValues(
                                      alpha: 0.75,
                                    ),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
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
                              '30s Previews',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.primary,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Vibe: $vibe',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Genre mood pill carousel
          SliverToBoxAdapter(
            child: SizedBox(
              height: 48,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: PulseSpacing.md,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: DiscoverProvider.genres.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final genre = DiscoverProvider.genres[index];
                  final selected = discover.selectedGenre == genre;
                  return Center(
                    child: Material(
                      color: selected
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: () => discover.selectGenre(genre),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: selected
                              ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: [
                                    BoxShadow(
                                      color: scheme.primaryContainer.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 12,
                                    ),
                                  ],
                                )
                              : null,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (selected) ...[
                                Icon(
                                  Icons.check_rounded,
                                  size: 15,
                                  color: scheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                genre,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: selected
                                      ? scheme.onPrimaryContainer
                                      : scheme.onSurfaceVariant,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          if (discover.status == DiscoverStatus.loading)
            ..._buildLoadingSlivers()
          else if (discover.status == DiscoverStatus.error)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _DiscoverErrorState(
                message: discover.errorMessage ?? 'Could not load music.',
                onRetry: discover.refresh,
              ),
            )
          else ...[
            // Section 1: Horizontal Carousel of Large Artwork Cards
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  PulseSpacing.md,
                  PulseSpacing.md,
                  PulseSpacing.md,
                  PulseSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Featured Picks',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'HI-RES FLOW',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.primary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 228,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: PulseSpacing.md,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: discover.featured.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: PulseSpacing.md),
                  itemBuilder: (context, index) {
                    final song = discover.featured[index];
                    final isCurrent = playback.songId == song.id;
                    return _FeaturedCard(
                      song: song,
                      isCurrent: isCurrent,
                      isPlaying: isCurrent && playback.isPlaying,
                      onTap: () => context
                          .read<AudioPlayerService>()
                          .playFromList(discover.featured, index),
                    );
                  },
                ),
              ),
            ),

            // Section 2: Vertical List of Tracks
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  PulseSpacing.md,
                  PulseSpacing.lg,
                  PulseSpacing.md,
                  PulseSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Fresh Previews',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('Tap to sample', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.md),
              sliver: SliverList.builder(
                itemCount: discover.tracks.length,
                itemBuilder: (context, index) {
                  final song = discover.tracks[index];
                  return SongTile(
                    song: song,
                    onTap: () => context
                        .read<AudioPlayerService>()
                        .playFromList(discover.tracks, index),
                  );
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildLoadingSlivers() {
    return [
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            PulseSpacing.md,
            PulseSpacing.md,
            PulseSpacing.md,
            PulseSpacing.sm,
          ),
          child: ShimmerBox(width: 140, height: 22),
        ),
      ),
      SliverToBoxAdapter(
        child: SizedBox(
          height: 218,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.md),
            scrollDirection: Axis.horizontal,
            itemCount: 4,
            separatorBuilder: (_, _) => const SizedBox(width: PulseSpacing.md),
            itemBuilder: (_, _) => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(
                  width: 164,
                  height: 164,
                  borderRadius: BorderRadius.all(Radius.circular(18)),
                ),
                SizedBox(height: 8),
                ShimmerBox(width: 120, height: 14),
                SizedBox(height: 6),
                ShimmerBox(width: 80, height: 12),
              ],
            ),
          ),
        ),
      ),
      const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            PulseSpacing.md,
            PulseSpacing.lg,
            PulseSpacing.md,
            PulseSpacing.sm,
          ),
          child: ShimmerBox(width: 130, height: 22),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: PulseSpacing.md),
        sliver: SliverList.builder(
          itemCount: 6,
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
                      ShimmerBox(width: 180, height: 14),
                      SizedBox(height: 6),
                      ShimmerBox(width: 110, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

class _FeaturedCard extends StatelessWidget {
  final Song song;
  final bool isCurrent;
  final bool isPlaying;
  final VoidCallback onTap;

  const _FeaturedCard({
    required this.song,
    required this.isCurrent,
    required this.isPlaying,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = song.hasPreview;

    return SizedBox(
      width: 164,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Opacity(
          opacity: enabled ? 1.0 : 0.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ArtworkImage(
                    url: song.artworkUrlLarge ?? song.artworkUrl,
                    size: 164,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        enabled ? '30s Pre' : 'Unavailable',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  if (isCurrent)
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: EqualizerBars(
                          isPlaying: isPlaying,
                          color: scheme.onPrimaryContainer,
                          size: 16,
                        ),
                      ),
                    )
                  else if (enabled)
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: scheme.primary,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: isCurrent ? scheme.primary : scheme.onSurface,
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
      ),
    );
  }
}

class _DiscoverErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _DiscoverErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(PulseSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: scheme.primary),
            const SizedBox(height: PulseSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: PulseSpacing.md),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'shimmer_box.dart';

class ArtworkImage extends StatelessWidget {
  final String? url;
  final double size;
  final BorderRadius borderRadius;
  final String? heroTag;

  const ArtworkImage({
    super.key,
    required this.url,
    required this.size,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cachePx = (size * dpr).round().clamp(96, 900);

    final content = ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: size,
        height: size,
        child: (url == null || url!.isEmpty)
            ? _DesignedFallback(size: size)
            : Image.network(
                url!,
                width: size,
                height: size,
                cacheWidth: cachePx,
                cacheHeight: cachePx,
                gaplessPlayback: true,
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded) return child;
                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: frame != null
                        ? child
                        : ShimmerBox(
                            width: size,
                            height: size,
                            borderRadius: borderRadius,
                          ),
                  );
                },
                errorBuilder: (context, _, _) => _DesignedFallback(size: size),
              ),
      ),
    );

    if (heroTag == null) return content;
    return Hero(tag: heroTag!, child: content);
  }
}

class _DesignedFallback extends StatelessWidget {
  final double size;

  const _DesignedFallback({required this.size});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.28),
            scheme.secondary.withValues(alpha: 0.22),
            scheme.surfaceContainerHighest,
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: size * 0.52,
          height: size * 0.52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.surface.withValues(alpha: 0.65),
            border: Border.all(
              color: scheme.primary.withValues(alpha: 0.45),
              width: 1.5,
            ),
          ),
          child: Icon(
            Icons.music_note_rounded,
            size: size * 0.26,
            color: scheme.primary,
          ),
        ),
      ),
    );
  }
}

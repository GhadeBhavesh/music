import 'package:flutter/material.dart';

class AnimatedHeartButton extends StatefulWidget {
  final bool isFavourite;
  final VoidCallback onPressed;
  final double iconSize;

  const AnimatedHeartButton({
    super.key,
    required this.isFavourite,
    required this.onPressed,
    this.iconSize = 22,
  });

  @override
  State<AnimatedHeartButton> createState() => _AnimatedHeartButtonState();
}

class _AnimatedHeartButtonState extends State<AnimatedHeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 45),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 0.92), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 25),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void didUpdateWidget(covariant AnimatedHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isFavourite && widget.isFavourite) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: widget.isFavourite
          ? 'Remove from favourites'
          : 'Add to favourites',
      child: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          onPressed: widget.onPressed,
          icon: ScaleTransition(
            scale: _scale,
            child: Icon(
              widget.isFavourite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: widget.iconSize,
              color: widget.isFavourite
                  ? scheme.secondary
                  : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

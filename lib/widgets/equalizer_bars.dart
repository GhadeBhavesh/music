import 'package:flutter/material.dart';

class EqualizerBars extends StatefulWidget {
  final bool isPlaying;
  final Color? color;
  final double size;

  const EqualizerBars({
    super.key,
    required this.isPlaying,
    this.color,
    this.size = 18,
  });

  @override
  State<EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<EqualizerBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    if (widget.isPlaying) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant EqualizerBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final barColor = widget.color ?? Theme.of(context).colorScheme.primary;
    final barWidth = (widget.size / 5).clamp(2.5, 4.0);

    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final v = widget.isPlaying ? _controller.value : 0.25;
            final h1 = 0.35 + 0.65 * v;
            final h2 = 0.35 + 0.65 * (1.0 - (v - 0.5).abs() * 2);
            final h3 = 0.35 + 0.65 * (1.0 - v);

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _Bar(
                  width: barWidth,
                  heightFactor: h1,
                  maxHeight: widget.size,
                  color: barColor,
                ),
                _Bar(
                  width: barWidth,
                  heightFactor: h2,
                  maxHeight: widget.size,
                  color: barColor,
                ),
                _Bar(
                  width: barWidth,
                  heightFactor: h3,
                  maxHeight: widget.size,
                  color: barColor,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double width;
  final double heightFactor;
  final double maxHeight;
  final Color color;

  const _Bar({
    required this.width,
    required this.heightFactor,
    required this.maxHeight,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: (maxHeight * heightFactor).clamp(4.0, maxHeight),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

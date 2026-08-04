import 'package:flutter/material.dart';

/// A warm glow that blooms outward from the exact point you touch —
/// like a lantern igniting from that spot. Wraps any child (usually a
/// gradient-filled button) and layers the glow + tap handling on top,
/// without changing the button's existing look.
///
/// Adapted from a CSS ":hover" reference effect — since this is a touch
/// app with no mouse cursor, the glow triggers on tap-down instead of
/// hover, which is the correct mobile equivalent of the same idea.
class LanternButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Color glowColor;

  const LanternButton({
    super.key,
    required this.child,
    required this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.glowColor = const Color(0xFFFFC773),
  });

  @override
  State<LanternButton> createState() => _LanternButtonState();
}

class _LanternButtonState extends State<LanternButton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _radius;
  late final Animation<double> _opacity;
  Offset? _touchPosition;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _radius = Tween<double>(begin: 0, end: 220).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _opacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.55), weight: 25),
      TweenSequenceItem(tween: Tween(begin: 0.55, end: 0.0), weight: 75),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _ignite(Offset position) {
    setState(() => _touchPosition = position);
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: GestureDetector(
        onTapDown: widget.onTap == null ? null : (details) => _ignite(details.localPosition),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: widget.borderRadius,
            onTap: widget.onTap,
            // Swap out the default Material ripple for our own glow —
            // otherwise you'd see both effects layered on top of each
            // other, which looks messy.
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            child: Stack(
              alignment: Alignment.center,
              children: [
                widget.child,
                if (_touchPosition != null)
                  IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        return CustomPaint(
                          size: Size.infinite,
                          painter: _GlowPainter(
                            center: _touchPosition!,
                            radius: _radius.value,
                            opacity: _opacity.value,
                            color: widget.glowColor,
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final double opacity;
  final Color color;

  _GlowPainter({required this.center, required this.radius, required this.opacity, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0 || radius <= 0) return;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant _GlowPainter oldDelegate) {
    return oldDelegate.radius != radius || oldDelegate.opacity != opacity || oldDelegate.center != center;
  }
}
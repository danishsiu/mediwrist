import 'package:flutter/material.dart';
import 'care_theme.dart';
import 'theme_palette.dart';

/// The mark's geometry, shared by the static mark below and the launch
/// sequence that draws it stroke by stroke. All sizes are for a mark whose
/// bounding square is [size].
double mediWristRingStroke(Size size) => size.shortestSide * 0.09;

double mediWristPulseStroke(Size size) => size.shortestSide * 0.085;

/// The ring's centerline circle.
Rect mediWristRingRect(Size size) =>
    Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide / 2 - mediWristRingStroke(size) / 2);

/// Heartbeat/EKG pulse line running through the ring's center — flat
/// baseline, a small notch, a tall spike, a deep dip, back to flat. One
/// open contour, drawn left to right.
Path mediWristPulsePath(Size size) {
  final center = size.center(Offset.zero);
  final innerRadius = size.shortestSide / 2 - mediWristRingStroke(size) * 1.4;
  Offset pt(double dx, double dy) => Offset(center.dx + dx * innerRadius, center.dy + dy * innerRadius);
  final points = [pt(-0.95, 0), pt(-0.52, 0), pt(-0.30, 0.20), pt(-0.08, -0.80), pt(0.12, 0.55), pt(0.32, 0), pt(0.95, 0)];
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final p in points.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  return path;
}

/// MediWrist's brand mark: a wristband ring with an EKG pulse waveform
/// running through its center, drawn entirely with Canvas — no SVG
/// package, no image asset, so it scales crisply at any size and needs
/// no asset registration.
class _MarkPainter extends CustomPainter {
  final Color ringColor;
  final Color glyphColor;

  const _MarkPainter({required this.ringColor, required this.glyphColor});

  @override
  void paint(Canvas canvas, Size size) {
    final ringStroke = mediWristRingStroke(size);
    final ringPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringStroke
      ..strokeCap = StrokeCap.round;
    final ring = mediWristRingRect(size);
    canvas.drawCircle(ring.center, ring.width / 2, ringPaint);

    final glyphPaint = Paint()
      ..color = glyphColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = mediWristPulseStroke(size)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(mediWristPulsePath(size), glyphPaint);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) {
    return oldDelegate.ringColor != ringColor || oldDelegate.glyphColor != glyphColor;
  }
}

/// The bare circular mark on its own — no background tile, no wordmark.
/// Defaults to the brand purple.
class MediWristMark extends StatelessWidget {
  final double size;
  final Color? ringColor;
  final Color? glyphColor;

  const MediWristMark({super.key, this.size = 32, this.ringColor, this.glyphColor});

  @override
  Widget build(BuildContext context) {
    final brand = AppPalettes.violet.zone;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(ringColor: ringColor ?? brand, glyphColor: glyphColor ?? brand),
      ),
    );
  }
}

/// The mark on a flat tile of the ward color — the wayfinding tab that
/// opens every caregiver screen. Flat on purpose: a wayfinding sign is
/// read, not admired, so it carries no gradient and no glow.
class MediWristTile extends StatelessWidget {
  final double size;
  final Color? color;
  final Color? glyphColor;

  const MediWristTile({super.key, this.size = 56, this.color, this.glyphColor});

  @override
  Widget build(BuildContext context) {
    final glyph = glyphColor ?? Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color ?? AppPalettes.violet.zone,
        borderRadius: Care.tileRadius(size),
      ),
      child: Center(
        child: MediWristMark(size: size * 0.58, ringColor: glyph, glyphColor: glyph),
      ),
    );
  }
}

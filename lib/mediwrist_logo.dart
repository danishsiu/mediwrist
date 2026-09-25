import 'package:flutter/material.dart';
import 'theme/palette.dart';
import 'theme/tokens.dart';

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

/// Where the R spike falls within one heartbeat, from its start.
const double heartbeatPeakAt = 0.49;

/// Appends one heartbeat to [path], starting on the baseline at ([x], [y]):
/// P wave, QRS spike, T wave, the shape everyone knows as a heartbeat. The
/// spike rises the full [height] above the baseline. The sign-in traces
/// draw with it; the mark and the status ring draw [mediWristPulsePath].
void addHeartbeat(Path path, double x, double y, {required double width, required double height}) {
  const points = [
    (0.0, 0.0),
    (0.14, 0.0),
    (0.21, -0.14),
    (0.28, 0.0),
    (0.36, 0.0),
    (0.41, 0.16),
    (heartbeatPeakAt, -1.0),
    (0.57, 0.48),
    (0.63, 0.0),
    (0.72, 0.0),
    (0.81, -0.24),
    (0.9, 0.0),
    (1.0, 0.0),
  ];
  for (final (dx, dy) in points) {
    path.lineTo(x + dx * width, y + dy * height);
  }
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
/// Defaults to the brand key colour.
class MediWristMark extends StatelessWidget {
  final double size;
  final Color? ringColor;
  final Color? glyphColor;

  const MediWristMark({super.key, this.size = 32, this.ringColor, this.glyphColor});

  @override
  Widget build(BuildContext context) {
    final brand = AppPalettes.brand.key;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(ringColor: ringColor ?? brand, glyphColor: glyphColor ?? brand),
      ),
    );
  }
}

/// The mark on a flat plaque in the key colour: the maker's badge set into
/// the unit. Flat on purpose: it isn't a key, so it carries no lip, and it
/// is read, not admired, so it carries no gradient and no glow.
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
        color: color ?? AppPalettes.brand.key,
        borderRadius: Mw.tileRadius(size),
      ),
      child: Center(
        child: MediWristMark(size: size * 0.58, ringColor: glyph, glyphColor: glyph),
      ),
    );
  }
}

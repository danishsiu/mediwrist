import 'package:flutter/material.dart';
import 'theme/palette.dart';

/// The status ring's geometry: a ring with a pulse through it, the shape the
/// app's first drawn mark had. All sizes are for a ring whose bounding
/// square is [size].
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
/// draw with it; the status ring draws [mediWristPulsePath].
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

/// MediWrist's logo: the owner's artwork (2026-10-06), a wristband band
/// in the logo teal with its cyan lit edge, and a white heartbeat running
/// through it. It is the artwork itself, cut from its #014052 ground
/// ([AppPalettes.logoGround]) and set on its own, with no plaque behind it,
/// so it reads exactly as drawn. The geometry above is the status ring's,
/// which keeps the ring-and-pulse shape the old drawn mark had.
class MediWristLogo extends StatelessWidget {
  /// The logo's height; its width follows the artwork's proportions.
  final double height;

  const MediWristLogo({super.key, this.height = 40});

  static const String asset = 'assets/images/mediwrist_logo.png';

  /// Width over height of the artwork.
  static const double aspectRatio = 841 / 490;

  double get width => height * aspectRatio;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'MediWrist',
      // Never let a frame pass with a hole where the logo goes.
      gaplessPlayback: true,
    );
  }
}

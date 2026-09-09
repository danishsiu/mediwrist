import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';
import 'theme_controller.dart';

/// MediWrist's brand mark: a wristband ring with an EKG pulse waveform
/// running through its center, drawn entirely with Canvas — no SVG
/// package, no image asset, so it scales crisply at any size and needs
/// no asset registration.
///
/// The mark stays a fixed brand violet regardless of the patient's
/// selected theme hue — a logo identity shouldn't reskin with the UI
/// accent the way ordinary chrome does.
class _MarkPainter extends CustomPainter {
  final Color ringColor;
  final Color glyphColor;

  const _MarkPainter({required this.ringColor, required this.glyphColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    final ringStroke = size.shortestSide * 0.09;
    final ringPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringStroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius - ringStroke / 2, ringPaint);

    // Heartbeat/EKG pulse line running through the ring's center — flat
    // baseline, a small notch, a tall spike, a deep dip, back to flat.
    final glyphPaint = Paint()
      ..color = glyphColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final innerRadius = radius - ringStroke * 1.4;
    Offset pt(double dx, double dy) => Offset(center.dx + dx * innerRadius, center.dy + dy * innerRadius);

    final path = Path()
      ..moveTo(pt(-0.95, 0).dx, pt(-0.95, 0).dy)
      ..lineTo(pt(-0.52, 0).dx, pt(-0.52, 0).dy)
      ..lineTo(pt(-0.30, 0.20).dx, pt(-0.30, 0.20).dy)
      ..lineTo(pt(-0.08, -0.80).dx, pt(-0.08, -0.80).dy)
      ..lineTo(pt(0.12, 0.55).dx, pt(0.12, 0.55).dy)
      ..lineTo(pt(0.32, 0).dx, pt(0.32, 0).dy)
      ..lineTo(pt(0.95, 0).dx, pt(0.95, 0).dy);

    canvas.drawPath(path, glyphPaint);
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) {
    return oldDelegate.ringColor != ringColor || oldDelegate.glyphColor != glyphColor;
  }
}

/// The bare circular mark on its own — no background tile, no wordmark.
/// Used wherever only the icon-sized brand symbol is needed.
class MediWristMark extends StatelessWidget {
  final double size;
  final Color? ringColor;
  final Color? glyphColor;

  const MediWristMark({super.key, this.size = 32, this.ringColor, this.glyphColor});

  static const Color _brandViolet = AppColors.violet;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MarkPainter(
          ringColor: ringColor ?? _brandViolet,
          glyphColor: glyphColor ?? _brandViolet,
        ),
      ),
    );
  }
}

/// Rounded gradient tile carrying the mark — the auth-screen replacement
/// for the previous heart-in-a-box, same footprint and shadow language.
class MediWristTile extends StatelessWidget {
  final double size;

  const MediWristTile({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.violet, Color(0xFF6D28D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.36),
        boxShadow: [
          BoxShadow(
            color: AppColors.violet.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: MediWristMark(size: size * 0.5, ringColor: Colors.white, glyphColor: Colors.white),
      ),
    );
  }
}

/// Compact mark + "MediWrist" wordmark lockup for in-app chrome (headers,
/// app bars). The mark keeps the fixed brand violet; the wordmark text
/// follows the current theme like any other chrome label.
class MediWristLogo extends StatelessWidget {
  final Axis direction;
  final double markSize;
  final double fontSize;
  final Color? textColor;

  const MediWristLogo({
    super.key,
    this.direction = Axis.horizontal,
    this.markSize = 26,
    this.fontSize = 17,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedTextColor = textColor ?? AppThemeScope.of(context).palette.foreground;
    final mark = MediWristMark(size: markSize);
    final word = Text(
      'MediWrist',
      style: GoogleFonts.sora(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: resolvedTextColor,
      ),
    );

    if (direction == Axis.vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [mark, const SizedBox(height: 6), word],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [mark, const SizedBox(width: 8), word],
    );
  }
}

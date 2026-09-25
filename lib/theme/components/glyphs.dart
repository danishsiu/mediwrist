import 'package:flutter/material.dart';

/// The legend glyphs whose Material versions are solid shapes: drawn here
/// in the same single stroke as the outlined heart, droplet and watch, so
/// every legend on a window reads as one printed set.
enum MwGlyphKind { motion, battery, signal }

class MwStrokeGlyph extends StatelessWidget {
  final MwGlyphKind kind;
  final double size;
  final Color color;

  const MwStrokeGlyph({super.key, required this.kind, required this.color, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(size: Size.square(size), painter: _GlyphPainter(kind: kind, color: color)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  final MwGlyphKind kind;
  final Color color;

  _GlyphPainter({required this.kind, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // Material's outlined icons draw a 2-unit line on a 24-unit grid.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 2 / 24
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    Offset at(double x, double y) => Offset(x * w / 24, y * w / 24);

    switch (kind) {
      case MwGlyphKind.motion:
        // A walking figure: head, a leaning body, a stride and a swing.
        canvas.drawCircle(at(13.5, 4.5), w * 1.9 / 24, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(at(12.5, 8.5).dx, at(12.5, 8.5).dy)
            ..lineTo(at(11, 14.5).dx, at(11, 14.5).dy)
            ..moveTo(at(11, 14.5).dx, at(11, 14.5).dy)
            ..lineTo(at(8.5, 17.5).dx, at(8.5, 17.5).dy)
            ..lineTo(at(7, 21).dx, at(7, 21).dy)
            ..moveTo(at(11, 14.5).dx, at(11, 14.5).dy)
            ..lineTo(at(14, 17).dx, at(14, 17).dy)
            ..lineTo(at(15, 21).dx, at(15, 21).dy)
            ..moveTo(at(8, 12).dx, at(8, 12).dy)
            ..lineTo(at(12, 9.5).dx, at(12, 9.5).dy)
            ..lineTo(at(15, 12).dx, at(15, 12).dy)
            ..lineTo(at(17.5, 12.5).dx, at(17.5, 12.5).dy),
          stroke,
        );
      case MwGlyphKind.battery:
        // An upright cell with its terminal, and one bar of charge inside.
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromPoints(at(7.5, 5), at(16.5, 21)), Radius.circular(w * 1.8 / 24)),
          stroke,
        );
        canvas.drawLine(at(10.5, 3), at(13.5, 3), stroke);
        canvas.drawLine(at(10.5, 16.5), at(13.5, 16.5), stroke);
        canvas.drawLine(at(10.5, 13), at(13.5, 13), stroke);
      case MwGlyphKind.signal:
        // Four rising bars.
        for (final (x, top) in [(5.0, 17.0), (9.67, 13.0), (14.33, 9.0), (19.0, 5.0)]) {
          canvas.drawLine(at(x, top), at(x, 20), stroke);
        }
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.kind != kind || old.color != color;
}

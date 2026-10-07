import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'palette.dart';
import 'tokens.dart';

/// The two shapes the whole system is moulded from, and the one rule they
/// carry: raised means you can press it, recessed means you read it.
///
/// Neither casts a shadow. Depth is the light falling across the moulding:
/// a raised key shows its darker underside (its lip), a recessed window its
/// shaded top edge and a catch-light along its lower edge.

RRect _rounded(Rect rect, double? radius) {
  final r = radius == null ? rect.shortestSide / 2 : math.min(radius, rect.shortestSide / 2);
  return RRect.fromRectAndRadius(rect, Radius.circular(r));
}

/// A raised key: its face, with the moulded underside showing along the
/// bottom. Pressing a key (see the button themes) moves its face down by
/// [sink] and leaves less of the [lip] showing, so the face sinks into the
/// body while the box it occupies stays put. A null [radius] is a stadium;
/// a square box with a radius of half its side is a round key.
class MwKeyShape extends OutlinedBorder {
  final double? radius;
  final double lip;
  final double sink;
  final Color lipColor;

  const MwKeyShape({
    this.radius,
    this.lip = Mw.lip,
    this.sink = 0,
    this.lipColor = const Color(0x40000000),
    super.side,
  });

  /// The same key held down.
  MwKeyShape get pressed => MwKeyShape(
    radius: radius,
    lip: Mw.pressedLip,
    sink: lip - Mw.pressedLip,
    lipColor: lipColor,
    side: side,
  );

  Rect _face(Rect rect) => Rect.fromLTRB(rect.left, math.min(rect.top + sink, rect.bottom), rect.right, rect.bottom);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rounded(_face(rect), radius).deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_rounded(_face(rect), radius));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rrect = _rounded(_face(rect), radius);
    if (lip > 0) {
      // The underside follows the key's own curve: the band between the key
      // and the key lifted by its lip.
      final band = Path.combine(
        PathOperation.difference,
        Path()..addRRect(rrect),
        Path()..addRRect(rrect.shift(Offset(0, -lip))),
      );
      canvas.drawPath(band, Paint()..color = lipColor);
    }
    if (side.style != BorderStyle.none && side.width > 0) {
      canvas.drawRRect(rrect.deflate(side.strokeInset), side.toPaint());
    }
  }

  @override
  MwKeyShape copyWith({BorderSide? side, double? lip, double? sink, Color? lipColor}) => MwKeyShape(
    radius: radius,
    lip: lip ?? this.lip,
    sink: sink ?? this.sink,
    lipColor: lipColor ?? this.lipColor,
    side: side ?? this.side,
  );

  @override
  ShapeBorder scale(double t) => MwKeyShape(
    radius: radius == null ? null : radius! * t,
    lip: lip * t,
    sink: sink * t,
    lipColor: lipColor,
    side: side.scale(t),
  );

  MwKeyShape _lerp(MwKeyShape a, MwKeyShape b, double t) => MwKeyShape(
    radius: (a.radius == null || b.radius == null) ? b.radius : lerpDouble(a.radius, b.radius, t),
    lip: lerpDouble(a.lip, b.lip, t)!,
    sink: lerpDouble(a.sink, b.sink, t)!,
    lipColor: Color.lerp(a.lipColor, b.lipColor, t)!,
    side: BorderSide.lerp(a.side, b.side, t),
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is MwKeyShape ? _lerp(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is MwKeyShape ? _lerp(this, b, t) : super.lerpTo(b, t);

  @override
  bool operator ==(Object other) =>
      other is MwKeyShape &&
      other.radius == radius &&
      other.lip == lip &&
      other.sink == sink &&
      other.lipColor == lipColor &&
      other.side == side;

  @override
  int get hashCode => Object.hash(radius, lip, sink, lipColor, side);
}

/// A recess moulded into the body: a window, a text field, a latched tab.
/// The top edge inside it falls into [shade]; a hair of [glint] catches
/// along the lower edge. A null [radius] is a stadium.
class MwWellShape extends OutlinedBorder {
  final double? radius;
  final Color shade;
  final Color? glint;
  final double depth;

  const MwWellShape({
    this.radius = Mw.wellRadius,
    required this.shade,
    this.glint,
    this.depth = Mw.recess,
    super.side,
  });

  /// The standard window recess in [p].
  factory MwWellShape.window(AppPalette p, {double radius = Mw.windowRadius, BorderSide side = BorderSide.none}) =>
      MwWellShape(radius: radius, shade: p.shade, glint: p.glint, side: side);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_rounded(rect, radius).deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addRRect(_rounded(rect, radius));

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final rrect = _rounded(rect, radius);
    paintRecess(canvas, rrect, shade: shade, glint: glint, depth: depth);
    if (side.style != BorderStyle.none && side.width > 0) {
      canvas.drawRRect(rrect.deflate(side.strokeInset), side.toPaint());
    }
  }

  @override
  MwWellShape copyWith({BorderSide? side}) =>
      MwWellShape(radius: radius, shade: shade, glint: glint, depth: depth, side: side ?? this.side);

  @override
  ShapeBorder scale(double t) => MwWellShape(
    radius: radius == null ? null : radius! * t,
    shade: shade,
    glint: glint,
    depth: depth * t,
    side: side.scale(t),
  );

  MwWellShape _lerp(MwWellShape a, MwWellShape b, double t) => MwWellShape(
    radius: (a.radius == null || b.radius == null) ? b.radius : lerpDouble(a.radius, b.radius, t),
    shade: Color.lerp(a.shade, b.shade, t)!,
    glint: Color.lerp(a.glint, b.glint, t),
    depth: lerpDouble(a.depth, b.depth, t)!,
    side: BorderSide.lerp(a.side, b.side, t),
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is MwWellShape ? _lerp(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is MwWellShape ? _lerp(this, b, t) : super.lerpTo(b, t);

  @override
  bool operator ==(Object other) =>
      other is MwWellShape &&
      other.radius == radius &&
      other.shade == shade &&
      other.glint == glint &&
      other.depth == depth &&
      other.side == side;

  @override
  int get hashCode => Object.hash(radius, shade, glint, depth, side);
}

/// Paints the inside of a recess: the shaded top edge following the
/// corners down, softened by a hair of blur, and the catch-light below.
void paintRecess(Canvas canvas, RRect rrect, {required Color shade, Color? glint, double depth = Mw.recess}) {
  canvas.save();
  canvas.clipRRect(rrect);
  final top = Path.combine(
    PathOperation.difference,
    Path()..addRRect(rrect.inflate(depth * 2)),
    Path()..addRRect(rrect.shift(Offset(0, depth))),
  );
  canvas.drawPath(
    top,
    Paint()
      ..color = shade
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, depth * 0.5),
  );
  if (glint != null) {
    final bottom = Path.combine(
      PathOperation.difference,
      Path()..addRRect(rrect.inflate(2)),
      Path()..addRRect(rrect.shift(const Offset(0, -1))),
    );
    canvas.drawPath(bottom, Paint()..color = glint);
  }
  canvas.restore();
}

/// A text field is a small recess you write into: the same shaded edge
/// under its outline. The outline keeps the floating label's gap.
class MwWellInputBorder extends OutlineInputBorder {
  final Color? shade;
  final double depth;

  const MwWellInputBorder({
    super.borderSide,
    super.borderRadius = const BorderRadius.all(Radius.circular(Mw.wellRadius)),
    super.gapPadding,
    this.shade,
    this.depth = Mw.recess,
  });

  @override
  MwWellInputBorder copyWith({BorderSide? borderSide, BorderRadius? borderRadius, double? gapPadding}) =>
      MwWellInputBorder(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
        gapPadding: gapPadding ?? this.gapPadding,
        shade: shade,
        depth: depth,
      );

  @override
  MwWellInputBorder scale(double t) => MwWellInputBorder(
    borderSide: borderSide.scale(t),
    borderRadius: borderRadius * t,
    gapPadding: gapPadding * t,
    shade: shade,
    depth: depth * t,
  );

  MwWellInputBorder _lerp(MwWellInputBorder a, MwWellInputBorder b, double t) => MwWellInputBorder(
    borderSide: BorderSide.lerp(a.borderSide, b.borderSide, t),
    borderRadius: BorderRadius.lerp(a.borderRadius, b.borderRadius, t)!,
    gapPadding: lerpDouble(a.gapPadding, b.gapPadding, t)!,
    shade: Color.lerp(a.shade, b.shade, t),
    depth: lerpDouble(a.depth, b.depth, t)!,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is MwWellInputBorder ? _lerp(a, this, t) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is MwWellInputBorder ? _lerp(this, b, t) : super.lerpTo(b, t);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) {
    final s = shade;
    if (s != null) paintRecess(canvas, borderRadius.toRRect(rect), shade: s, depth: depth);
    super.paint(
      canvas,
      rect,
      gapStart: gapStart,
      gapExtent: gapExtent,
      gapPercentage: gapPercentage,
      textDirection: textDirection,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MwWellInputBorder &&
      other.borderSide == borderSide &&
      other.borderRadius == borderRadius &&
      other.gapPadding == gapPadding &&
      other.shade == shade &&
      other.depth == depth;

  @override
  int get hashCode => Object.hash(borderSide, borderRadius, gapPadding, shade, depth);
}

/// Draws [path] as a line engraved into the body: its lit lower side in
/// [AppPalette.glint], then the cut itself.
void engrave(Canvas canvas, Path path, AppPalette p, {double width = 1.5, Color? cut, bool onBody = false}) {
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(path.shift(const Offset(0, 1)), paint..color = onBody ? p.bodyGlint : p.glint);
  canvas.drawPath(path, paint..color = cut ?? (onBody ? p.bodyShade : p.shade));
}

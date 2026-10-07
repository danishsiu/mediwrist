import 'package:flutter/material.dart';
import '../molding.dart';
import '../palette.dart';
import '../tokens.dart';

/// An indicator light set into the body: a flat lens in the status colour
/// inside a thin bezel. It says one thing (the wristband is connected, a
/// reading is in range, a countdown step is current) and always sits beside
/// words that say it too. It never blinks.
class MwLed extends StatelessWidget {
  final AppPalette palette;
  final LedState state;
  final double size;

  const MwLed({super.key, required this.palette, required this.state, this.size = 10});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: p.ledColor(state)),
        duration: Mw.motion(context, Mw.stateChange),
        curve: Mw.settle,
        builder: (context, color, _) => CustomPaint(
          size: Size.square(size),
          painter: _LedPainter(
            lens: color ?? p.ledColor(state),
            // Amber is too pale to hold its own edge on a light window.
            bezel: state == LedState.warn ? p.warnInk : (state == LedState.off ? p.edge : p.shade),
          ),
        ),
      ),
    );
  }
}

class _LedPainter extends CustomPainter {
  final Color lens;
  final Color bezel;

  _LedPainter({required this.lens, required this.bezel});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = lens);
    canvas.drawCircle(
      c,
      r - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = bezel,
    );
  }

  @override
  bool shouldRepaint(_LedPainter old) => old.lens != lens || old.bezel != bezel;
}

/// A reading placed on its range: a groove cut into the window, the safe
/// span of it lit faintly green, and the reading as a bead sitting in it.
/// Position and width are data; nothing is drawn for looks.
class MwRangeGroove extends StatelessWidget {
  final AppPalette palette;
  final double? value;
  final double min;
  final double max;
  final double safeMin;
  final double safeMax;
  final LedState state;
  final String semanticLabel;

  const MwRangeGroove({
    super.key,
    required this.palette,
    required this.value,
    required this.min,
    required this.max,
    required this.safeMin,
    required this.safeMax,
    required this.state,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          height: 18,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            // The bead slides to a new reading rather than jumping.
            tween: Tween(end: value ?? double.nan),
            duration: Mw.motion(context, Mw.stateChange),
            curve: Mw.settle,
            builder: (context, v, _) => CustomPaint(
              painter: _GroovePainter(
                palette: palette,
                value: value == null || v.isNaN ? value : v,
                min: min,
                max: max,
                safeMin: safeMin,
                safeMax: safeMax,
                state: state,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GroovePainter extends CustomPainter {
  final AppPalette palette;
  final double? value;
  final double min, max, safeMin, safeMax;
  final LedState state;

  _GroovePainter({
    required this.palette,
    required this.value,
    required this.min,
    required this.max,
    required this.safeMin,
    required this.safeMax,
    required this.state,
  });

  static const _groove = 8.0;
  static const _bead = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    const inset = _bead + 1;
    final span = size.width - inset * 2;
    double x(double v) => inset + span * ((v - min) / (max - min)).clamp(0.0, 1.0);
    final cy = size.height / 2;
    final track = RRect.fromLTRBR(0, cy - _groove / 2, size.width, cy + _groove / 2, const Radius.circular(_groove / 2));

    canvas.drawRRect(track, Paint()..color = p.groove);
    final lit = RRect.fromLTRBR(
      x(safeMin),
      cy - _groove / 2,
      x(safeMax),
      cy + _groove / 2,
      const Radius.circular(_groove / 2),
    );
    canvas.drawRRect(lit, Paint()..color = p.safe.withValues(alpha: p.isDark ? 0.45 : 0.32));
    paintRecess(canvas, track, shade: p.shade, depth: 1.5);

    final v = value;
    if (v == null) return;
    final c = Offset(x(v), cy);
    // The bead: a raised face with its status lens in the middle.
    canvas.drawCircle(c.translate(0, 1), _bead, Paint()..color = p.lip);
    canvas.drawCircle(c, _bead, Paint()..color = p.face);
    canvas.drawCircle(c, _bead - 2.5, Paint()..color = state == LedState.off ? p.edge : p.ledColor(state));
    if (state == LedState.warn) {
      canvas.drawCircle(
        c,
        _bead - 3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = p.warnInk,
      );
    }
  }

  @override
  bool shouldRepaint(_GroovePainter old) =>
      old.palette != palette ||
      old.value != value ||
      old.min != min ||
      old.max != max ||
      old.safeMin != safeMin ||
      old.safeMax != safeMax ||
      old.state != state;
}

/// A rule engraved across the body or a window: where a group ends.
class MwEngravedRule extends StatelessWidget {
  final AppPalette palette;
  final double height;

  /// Cut straight into the body rather than inside a window.
  final bool onBody;

  const MwEngravedRule({super.key, required this.palette, this.height = 12, this.onBody = false});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _RulePainter(palette, onBody: onBody)),
      ),
    );
  }
}

class _RulePainter extends CustomPainter {
  final AppPalette palette;
  final bool onBody;

  _RulePainter(this.palette, {required this.onBody});

  @override
  void paint(Canvas canvas, Size size) {
    final y = (size.height / 2).floorToDouble() + 0.5;
    final cut = onBody ? palette.bodyShade : palette.hairline;
    engrave(
      canvas,
      Path()
        ..moveTo(0, y)
        ..lineTo(size.width, y),
      palette,
      width: 1,
      cut: cut,
      onBody: onBody,
    );
  }

  @override
  bool shouldRepaint(_RulePainter old) => old.palette != palette || old.onBody != onBody;
}

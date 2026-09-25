import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../mediwrist_logo.dart';
import '../palette.dart';
import '../theme_data.dart';
import '../tokens.dart';
import '../typography.dart';
import 'indicators.dart';
import 'window.dart';

/// What the status panel says, in order of urgency: no readings to judge
/// yet, readings in range, a reading out of range, a fall.
enum RingState { waiting, clear, check, fall }

/// The status ring: the MediWrist mark's own ring, lit in the status colour
/// in a channel moulded into the unit, with the mark's pulse inside it.
///
/// Status is said by the ring's shape as well as its colour, so it never
/// rests on colour alone:
/// - clear: the ring is whole;
/// - check: it is notched at the top;
/// - fall: it is broken into pieces;
/// - waiting: it is a ring of dots, and the pulse inside is a flat line.
///
/// A change of state redraws the new mark once, clockwise from the top.
/// Nothing loops, even during a fall.
class MwStatusRing extends StatelessWidget {
  final AppPalette palette;
  final RingState state;
  final double size;

  const MwStatusRing({super.key, required this.palette, required this.state, this.size = Mw.ring});

  /// The lit arcs of each state's mark, as (start, sweep) in degrees
  /// clockwise from the top. Every state's pattern is different.
  static List<(double, double)> marksFor(RingState state) => switch (state) {
    RingState.clear => const [(0, 360)],
    RingState.check => const [(24, 312)],
    RingState.fall => [for (var i = 0; i < 6; i++) (i * 60.0 + 13, 34)],
    RingState.waiting => [for (var i = 0; i < 36; i++) (i * 10.0 + 5, 0.5)],
  };

  /// Each colour clears 3:1 on the panel it is painted on; the amber itself
  /// is too pale for that, so caution draws in its ink.
  static Color colorFor(AppPalette p, RingState state) => switch (state) {
    RingState.clear => p.safe,
    RingState.check => p.warnInk,
    RingState.fall => p.danger,
    RingState.waiting => p.edge,
  };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(palette, state);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        key: ValueKey(state),
        tween: Tween(begin: 0, end: 1),
        duration: Mw.motion(context, Mw.stateChange),
        curve: Mw.settle,
        builder: (context, t, _) => CustomPaint(
          size: Size.square(size),
          painter: _RingPainter(palette: palette, state: state, color: color, drawn: t),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final AppPalette palette;
  final RingState state;
  final Color color;
  final double drawn;

  _RingPainter({required this.palette, required this.state, required this.color, required this.drawn});

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final c = size.center(Offset.zero);
    final channel = size.shortestSide * 0.115;
    final r = size.shortestSide / 2 - channel / 2 - 1;
    final ring = Rect.fromCircle(center: c, radius: r);

    // The channel the light sits in, with its upper wall in shade.
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = channel
        ..color = p.groove,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r + channel / 2 - 0.75),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = p.shade,
    );

    final lit = Paint()
      ..style = PaintingStyle.stroke
      // While waiting the ring is a line of fine dots, not beads of light.
      ..strokeWidth = state == RingState.waiting ? channel * 0.3 : channel - 6
      ..strokeCap = StrokeCap.round
      ..color = color;
    final reach = 360 * drawn;
    for (final (start, sweep) in MwStatusRing.marksFor(state)) {
      final end = math.min(start + sweep, reach);
      if (end < start) continue;
      double rad(double deg) => (deg - 90) * math.pi / 180;
      if (sweep >= 360 && drawn >= 1) {
        canvas.drawCircle(c, r, lit..strokeCap = StrokeCap.butt);
      } else {
        canvas.drawArc(ring, rad(start), rad(end) - rad(start) + 0.0001, false, lit);
      }
    }

    // The mark's pulse inside the ring; while waiting, a flat line.
    final glyph = (r - channel / 2) * 2 * 0.78;
    final box = Rect.fromCenter(center: c, width: glyph, height: glyph);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.04
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: color.a * drawn);
    if (state == RingState.waiting) {
      canvas.drawLine(box.centerLeft.translate(glyph * 0.08, 0), box.centerRight.translate(-glyph * 0.08, 0), stroke);
    } else {
      canvas.drawPath(mediWristPulsePath(box.size).shift(box.topLeft), stroke);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.state != state || old.color != color || old.drawn != drawn || old.palette != palette;
}

/// The status panel: the one thing a caregiver reads in under a second. A
/// window holding the ring (or, during a fall on Vitals, the round Call key
/// that takes its place), a large headline and one supporting line, centred
/// like the face of the unit. Caution tints the window amber and a fall
/// tints it red; the other states keep the plain recess.
///
/// With a [footer] (the connection and the time on Vitals), an engraved
/// rule sets it apart.
class MwStatusPanel extends StatelessWidget {
  final AppPalette palette;
  final RingState state;
  final String headline;
  final String? detail;

  /// Takes the ring's place: the Call key during a fall.
  final Widget? lead;

  /// The ring's diameter. Vitals sizes it so the whole face fits on one
  /// screen; elsewhere it keeps the standard size.
  final double ringSize;

  /// Responses under the words, full width.
  final Widget? child;
  final Widget? footer;

  const MwStatusPanel({
    super.key,
    required this.palette,
    required this.state,
    required this.headline,
    this.detail,
    this.lead,
    this.child,
    this.footer,
    this.ringSize = Mw.ring,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final (tint, edge) = switch (state) {
      RingState.check => (p.warnWash, p.warn.withValues(alpha: 0.6)),
      RingState.fall => (p.dangerWash, p.danger.withValues(alpha: 0.55)),
      _ => (null, null),
    };
    final headlineStyle = switch (state) {
      RingState.fall => text.criticalHeadline.copyWith(color: p.dangerInk),
      RingState.check => text.headlineMedium!.copyWith(color: p.warnInk),
      _ => text.headlineMedium!,
    };
    final fade = Mw.motion(context, Mw.stateChange);

    return MwWindow(
      palette: p,
      tint: tint,
      edge: edge,
      padding: EdgeInsets.fromLTRB(Mw.gutter, Mw.space4, Mw.gutter, footer == null ? Mw.space5 : Mw.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: AnimatedSwitcher(
              duration: fade,
              child: KeyedSubtree(
                key: ValueKey(lead == null ? 'ring' : 'lead'),
                child: lead ?? MwStatusRing(palette: p, state: state, size: ringSize),
              ),
            ),
          ),
          const SizedBox(height: Mw.space3),
          Semantics(
            liveRegion: true,
            child: AnimatedDefaultTextStyle(
              duration: fade,
              style: headlineStyle,
              textAlign: TextAlign.center,
              child: Text(headline, textAlign: TextAlign.center),
            ),
          ),
          if (detail case final line?) ...[
            const SizedBox(height: Mw.space1),
            Text(line, textAlign: TextAlign.center, style: text.bodyMedium),
          ],
          if (child case final responses?) ...[const SizedBox(height: Mw.space5), responses],
          if (footer case final foot?) ...[
            const SizedBox(height: Mw.space3),
            MwEngravedRule(palette: p),
            const SizedBox(height: Mw.space1),
            foot,
          ],
        ],
      ),
    );
  }
}

/// The round red Call key: the base station's help button. During a fall
/// on Vitals and Alerts it stands where the ring was, so the thing that is
/// wrong and the thing to do about it are the same object.
class MwCallKey extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final double size;

  const MwCallKey({
    super.key,
    required this.palette,
    required this.onPressed,
    this.label = 'Call patient',
    this.busy = false,
    this.size = Mw.ring,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    // The most important key in the app grows with the caregiver's text
    // size (up to 1.3x), so its legend is never the smallest words on it.
    final size = this.size * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    final style = MwKeys.of(
      face: p.dangerKey,
      legend: Colors.white,
      lipColor: p.dangerLip,
      disabledFace: p.dangerKey.withValues(alpha: 0.72),
      disabledLegend: Colors.white,
      radius: 999,
      minimumSize: Size.square(size),
      padding: const EdgeInsets.all(Mw.space4),
      textStyle: Theme.of(context).textTheme.labelLarge,
    ).copyWith(fixedSize: WidgetStatePropertyAll(Size.square(size)));
    return FilledButton(
      // The one heavy knock in the app: the help button should feel like one.
      onPressed: busy || onPressed == null
          ? null
          : () {
              HapticFeedback.heavyImpact();
              onPressed!();
            },
      style: style,
      child: SizedBox(
        width: size * 0.72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const SizedBox.square(
                dimension: 34,
                child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
              )
            else
              const Icon(Icons.call_rounded, size: 40),
            const SizedBox(height: Mw.space2),
            // Two lines before it ever shrinks: "Call / patient" at full size.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: size * 0.72),
                  child: Text(busy ? 'Calling…' : label, maxLines: 2, textAlign: TextAlign.center),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The two responses to a fall, stacked full width within thumb reach:
/// call the wearer (the red key) or mark them safe (the green key that puts
/// the alarm out). Each shows its own progress, so a slow call or network
/// write never reads as a dead key. Where the round [MwCallKey] already
/// stands above, [showCall] is false and only "Mark as safe" remains.
class MwEmergencyKeys extends StatelessWidget {
  final AppPalette palette;
  final String callLabel;
  final bool calling;
  final bool clearing;
  final bool showCall;
  final VoidCallback? onCall;
  final VoidCallback? onMarkSafe;

  const MwEmergencyKeys({
    super.key,
    required this.palette,
    required this.onCall,
    required this.onMarkSafe,
    this.callLabel = 'Call patient',
    this.calling = false,
    this.clearing = false,
    this.showCall = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    Widget progress(Color color) =>
        SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: color));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showCall) ...[
          FilledButton.icon(
            onPressed: calling || onCall == null
                ? null
                : () {
                    HapticFeedback.heavyImpact();
                    onCall!();
                  },
            style: MwKeys.danger(p),
            icon: calling ? progress(Colors.white) : const Icon(Icons.call_rounded),
            label: Text(calling ? 'Calling…' : callLabel),
          ),
          const SizedBox(height: Mw.space3),
        ],
        FilledButton.icon(
          onPressed: clearing || onMarkSafe == null
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  onMarkSafe!();
                },
          style: MwKeys.safe(p),
          icon: clearing ? progress(p.safeInk) : const Icon(Icons.check_circle_outline_rounded),
          label: Text(clearing ? 'Clearing…' : 'Mark as safe'),
        ),
      ],
    );
  }
}

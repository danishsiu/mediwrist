import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/mediwrist_theme.dart';

/// Non-dismissible countdown shown the instant a fall is detected.
/// If nobody cancels it within [seconds], onExpire() fires automatically
/// — this is what makes emergency calling work even if the wristband
/// wearer is unconscious and can't tap anything themselves.
class FallCountdownDialog extends StatefulWidget {
  final AppPalette palette;
  final int seconds;
  final Future<void> Function() onExpire;
  final Future<void> Function() onCancel;
  final Future<void> Function() onCallNow;

  /// Whether the fall is still on. When it's cleared somewhere else (the
  /// notification's "Mark as safe", another phone), the dialog stops its
  /// countdown and closes, so it can never call about a fall that's over.
  final ValueListenable<bool>? active;

  const FallCountdownDialog({
    super.key,
    required this.palette,
    required this.seconds,
    required this.onExpire,
    required this.onCancel,
    required this.onCallNow,
    this.active,
  });

  @override
  State<FallCountdownDialog> createState() => _FallCountdownDialogState();
}

enum _Resolution { none, calling, clearing }

class _FallCountdownDialogState extends State<FallCountdownDialog> {
  late int _secondsLeft;
  Timer? _timer;
  bool _resolving = false;
  _Resolution _resolution = _Resolution.none;
  final _scroll = ScrollController();

  void _onActiveChanged() {
    if (widget.active?.value != false || _resolving) return;
    _resolving = true;
    _timer?.cancel();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void initState() {
    super.initState();
    widget.active?.addListener(_onActiveChanged);
    _secondsLeft = widget.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        _finish(widget.onExpire, _Resolution.calling);
      }
    });
  }

  @override
  void dispose() {
    widget.active?.removeListener(_onActiveChanged);
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _finish(Future<void> Function() action, _Resolution resolution) async {
    if (_resolving) return;
    _resolving = true;
    _timer?.cancel();
    if (mounted) setState(() => _resolution = resolution);
    await action();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final text = Theme.of(context).textTheme;
    final calling = _resolution == _Resolution.calling;

    // How much screen there is per unit of text. When it runs short the
    // extras give way before the words do: the ring shrinks, then the step
    // track goes; the explanation and the two responses always stay.
    final budget = MediaQuery.sizeOf(context).height / MediaQuery.textScalerOf(context).scale(1);
    final showSteps = budget >= 400;
    final tight = !showSteps;
    final ring = budget >= 660 ? 132.0 : (showSteps ? 112.0 : 76.0);

    // Semantic danger red stays constant regardless of theme — this is a
    // safety-critical alert, not a place for brand-color variation.
    return Dialog(
      backgroundColor: p.face,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        // The two responses are pinned below everything else, so however
        // small the phone or large the text, they never scroll out of
        // reach — only the explanation above them does, and a visible
        // scrollbar says so when it has to.
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: Scrollbar(
                controller: _scroll,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(Mw.space6, tight ? Mw.space4 : Mw.space6, Mw.space6, Mw.space2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        liveRegion: true,
                        // On the tightest screens the headline holds one line
                        // and scales down, still the largest words here,
                        // rather than pushing the instruction out of view.
                        child: tight
                            ? FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Fall Detected',
                                  maxLines: 1,
                                  style: text.criticalHeadline.copyWith(color: p.dangerInk),
                                ),
                              )
                            : Text(
                                'Fall Detected',
                                textAlign: TextAlign.center,
                                style: text.criticalHeadline.copyWith(color: p.dangerInk),
                              ),
                      ),
                      if (showSteps) ...[const SizedBox(height: Mw.space4), _StepTrack(palette: p, current: calling ? 2 : 1)],
                      SizedBox(height: tight ? 12 : 16),
                      Center(
                        child: _CountdownRing(
                          palette: p,
                          secondsLeft: _secondsLeft.clamp(0, widget.seconds),
                          total: widget.seconds,
                          diameter: ring,
                        ),
                      ),
                      SizedBox(height: tight ? 10 : 16),
                      Text(
                        calling
                            ? 'Calling the patient now.'
                            : 'The patient will be called automatically when the countdown ends.',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium!.copyWith(color: p.ink),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Mw.space6, Mw.space3, Mw.space6, Mw.space5),
              child: MwEmergencyKeys(
                palette: p,
                callLabel: 'Call now',
                calling: calling,
                clearing: _resolution == _Resolution.clearing,
                onCall: _resolving ? null : () => _finish(widget.onCallNow, _Resolution.calling),
                onMarkSafe: _resolving ? null : () => _finish(widget.onCancel, _Resolution.clearing),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Detected → Countdown → Calling, as three indicators. Only the current
/// step is lit; finished steps are checked off and later ones stay dark, so
/// exactly one light says where the response is. The ring below is what
/// moves.
class _StepTrack extends StatelessWidget {
  final AppPalette palette;
  final int current;

  const _StepTrack({required this.palette, required this.current});

  static const _steps = ['Detected', 'Countdown', 'Calling'];

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    // Wide enough for the longest label ("Countdown") at any font size.
    final labelBox = MediaQuery.textScalerOf(context).scale(text.labelSmall!.fontSize!) * 6.4;
    return Semantics(
      label: 'Step ${current + 1} of 3: ${_steps[current]}',
      child: ExcludeSemantics(
        // Steps and connectors share the width by flex, so the track can
        // never be wider than the dialog; labels shrink to fit their step.
        child: Row(
          children: [
            for (var i = 0; i < _steps.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 24),
                    color: i <= current ? p.danger.withValues(alpha: 0.6) : p.hairline,
                  ),
                ),
              Expanded(
                flex: 3,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 16,
                      child: Center(
                        child: i < current
                            ? Icon(Icons.check_circle_rounded, size: 16, color: p.dangerInk.withValues(alpha: 0.8))
                            : MwLed(palette: p, state: i == current ? LedState.danger : LedState.off, size: 12),
                      ),
                    ),
                    const SizedBox(height: Mw.space2),
                    // Every label sits in the same-width box before it's
                    // fitted, so all three shrink together rather than only
                    // the longest one.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(
                        width: labelBox,
                        child: Text(
                          _steps[i],
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: text.labelSmall!.copyWith(
                            color: i == current ? p.dangerInk : (i < current ? p.inkSoft : p.inkFaint),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The seconds left, inside a red ring in a moulded channel that drains
/// continuously rather than in one-second jumps.
class _CountdownRing extends StatelessWidget {
  final AppPalette palette;
  final int secondsLeft;
  final int total;
  final double diameter;

  const _CountdownRing({required this.palette, required this.secondsLeft, required this.total, this.diameter = 132});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final reduce = Mw.reduceMotion(context);
    return Semantics(
      label: '$secondsLeft ${secondsLeft == 1 ? 'second' : 'seconds'} until the patient is called',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: diameter,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: total == 0 ? 0 : secondsLeft / total),
            duration: reduce ? Duration.zero : const Duration(seconds: 1),
            curve: Curves.linear,
            builder: (context, fraction, child) => CustomPaint(
              painter: _RingPainter(palette: p, fraction: fraction),
              child: child,
            ),
            // The ring is a fixed instrument; at large font sizes its
            // reading scales down inside it rather than spilling out.
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$secondsLeft',
                        style: MwType.figure(p, size: 52, color: p.dangerInk),
                      ),
                      const SizedBox(height: 2),
                      Text(secondsLeft == 1 ? 'second' : 'seconds', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final AppPalette palette;
  final double fraction;

  _RingPainter({required this.palette, required this.fraction});

  @override
  void paint(Canvas canvas, Size size) {
    final channel = size.shortestSide * 0.1;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - channel / 2 - 1;
    final arcRect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = channel
        ..color = palette.groove,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r + channel / 2 - 0.75),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        // By night the shade is black, which on the dialog's lifted charcoal
        // drew a hard crescent over the ring; a step darker than the channel
        // keeps the moulded edge without the stray line.
        ..color = palette.isDark ? Color.lerp(palette.groove, palette.shade, 0.35)! : palette.shade,
    );
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * fraction.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = channel - 4
        ..strokeCap = StrokeCap.round
        ..color = palette.danger,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.fraction != fraction || old.palette != palette;
}

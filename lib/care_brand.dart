import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'care_theme.dart';
import 'mediwrist_logo.dart';
import 'theme_palette.dart';

/// The two brand moments outside the caregiver's working screens: the
/// sign-in wall, and the launch sequence between sign-in and the app.
/// Both are drawn in the palette's own tones and honor "Remove animations".

/// Heavy start, long soft landing: things settle rather than stop.
const _settleCurve = Cubic(0.32, 0.72, 0, 1);

/// How a monitor trace writes itself across the wall.
const _write = Cubic(0.45, 0.05, 0.25, 1);

// ---------------------------------------------------------------------------
// Sign-in wall: a quiet two-channel monitor
// ---------------------------------------------------------------------------

/// Where the heartbeats sit on the sign-in wall, from the form's center.
/// Shared by both channels so each oxygen pulse follows its own heartbeat.
const _beatOffsets = [-300.0, -150.0, 92.0, 242.0];
const _beatWidth = 58.0;
const _beatHeight = 24.0;

/// The heartbeat channel's R spike, within a beat.
const _rPeakAt = 0.49;

/// The pulse reaches the fingertip a moment after the heart beats; a real
/// monitor shows the oxygen wave's rise just behind the ECG spike.
const _pulseTransit = 14.0;

/// The engraved tone both channels are drawn in: the wall's own ramp, not
/// the ward color, which only ever orients.
Color _engraved(AppPalette p, {double light = 0.55, double dark = 0.7}) =>
    p.edge.withValues(alpha: p.isDark ? dark : light);

/// Where a left-to-right trace crosses x, for its writing point.
Offset? _pointAt(Path path, double x) {
  for (final metric in path.computeMetrics()) {
    // The trace only ever moves rightwards, so a binary search on the
    // distance along it finds x.
    var lo = 0.0, hi = metric.length;
    for (var i = 0; i < 24; i++) {
      final m = (lo + hi) / 2;
      final t = metric.getTangentForOffset(m);
      if (t == null) return null;
      if (t.position.dx < x) {
        lo = m;
      } else {
        hi = m;
      }
    }
    return metric.getTangentForOffset(lo)?.position;
  }
  return null;
}

/// Draws [path] up to [head], with a monitor's writing point while it's
/// still being written.
void _writeTrace(Canvas canvas, Path path, Rect bounds, double progress, Paint paint, Color point) {
  final head = bounds.left + bounds.width * progress;
  canvas.save();
  canvas.clipRect(Rect.fromLTRB(bounds.left - 2, bounds.top, head, bounds.bottom));
  canvas.drawPath(path, paint);
  canvas.restore();
  if (progress > 0 && progress < 1) {
    final at = _pointAt(path, head);
    if (at != null) canvas.drawCircle(at, 3, Paint()..color = point);
  }
}

/// The sign-in screen's wall. Centers the form on it and, in the free wall
/// below the form, runs the second channel of a bedside monitor: the
/// blood-oxygen pulse wave, answering the heartbeat trace that runs through
/// the brand tile above. It writes itself in just after the heartbeat does.
///
/// It lays the form out itself, so it knows exactly where the form ends and
/// only ever draws into empty wall: on a short screen, or with the keyboard
/// up, the wave steps aside rather than running behind a link.
class LoginWall extends StatefulWidget {
  final AppPalette palette;

  /// The visible height to fill, so a short form still sits centered.
  final double minHeight;
  final Widget child;

  const LoginWall({super.key, required this.palette, required this.minHeight, required this.child});

  @override
  State<LoginWall> createState() => _LoginWallState();
}

class _LoginWallState extends State<LoginWall> with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  // Starts a beat after the heartbeat trace, which takes 1.4s.
  late final CurvedAnimation _progress = CurvedAnimation(parent: _draw, curve: const Interval(0.2, 1, curve: _write));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (Care.reduceMotion(context)) {
      _draw.value = 1;
    } else {
      _draw.forward();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _LoginWallFrame(
      palette: widget.palette,
      minHeight: widget.minHeight,
      progress: _progress,
      child: widget.child,
    );
  }
}

class _LoginWallFrame extends SingleChildRenderObjectWidget {
  final AppPalette palette;
  final double minHeight;
  final Animation<double> progress;

  const _LoginWallFrame({required this.palette, required this.minHeight, required this.progress, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLoginWall(palette: palette, minHeight: minHeight, progress: progress);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderLoginWall)
      ..palette = palette
      ..minHeight = minHeight
      ..progress = progress;
  }
}

class _RenderLoginWall extends RenderBox with RenderObjectWithChildMixin<RenderBox> {
  _RenderLoginWall({required this._palette, required this._minHeight, required this._progress});

  static const _maxFormWidth = 420.0;
  static const _padding = 32.0;
  static const _waveHeight = 20.0;
  static const _waveWidth = 76.0;

  AppPalette _palette;
  set palette(AppPalette value) {
    if (value == _palette) return;
    _palette = value;
    markNeedsPaint();
  }

  double _minHeight;
  set minHeight(double value) {
    if (value == _minHeight) return;
    _minHeight = value;
    markNeedsLayout();
  }

  Animation<double> _progress;
  set progress(Animation<double> value) {
    if (value == _progress) return;
    if (attached) _progress.removeListener(markNeedsPaint);
    _progress = value;
    if (attached) _progress.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _progress.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _progress.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! BoxParentData) child.parentData = BoxParentData();
  }

  BoxConstraints _formConstraints(double width) =>
      BoxConstraints(maxWidth: math.max(0, math.min(_maxFormWidth, width - Care.gutter * 2)));

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final form = child?.getDryLayout(_formConstraints(constraints.maxWidth)) ?? Size.zero;
    return constraints.constrain(Size(constraints.maxWidth, math.max(_minHeight, form.height + _padding * 2)));
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final form = child;
    if (form == null) {
      size = constraints.constrain(Size(width, _minHeight));
      return;
    }
    form.layout(_formConstraints(width), parentUsesSize: true);
    size = constraints.constrain(Size(width, math.max(_minHeight, form.size.height + _padding * 2)));
    (form.parentData! as BoxParentData).offset = Offset(
      (size.width - form.size.width) / 2,
      (size.height - form.size.height) / 2,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final form = child;
    if (form == null) return false;
    return result.addWithPaintOffset(
      offset: (form.parentData! as BoxParentData).offset,
      position: position,
      hitTest: (result, transformed) => form.hitTest(result, position: transformed),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = (child.parentData! as BoxParentData).offset;
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final form = child;
    if (form == null) return;
    final at = (form.parentData! as BoxParentData).offset;
    final formBottom = at.dy + form.size.height;
    // Centered in the free wall below the form, and only there: the crest
    // stays well clear of the form's last line, or the wave isn't drawn.
    final baseline = math.min((formBottom + size.height + _waveHeight) / 2, size.height - 28);
    if (baseline - _waveHeight - 20 >= formBottom && _progress.value > 0) {
      final canvas = context.canvas;
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      _drawWave(canvas, baseline);
      canvas.restore();
    }
    context.paintChild(form, offset + at);
  }

  /// The blood-oxygen pulse wave: flat between beats, then a steep rise, a
  /// rounded crest, the small notch as the heart's valve closes, and a slow
  /// run-off. One pulse just after each heartbeat on the channel above.
  void _drawWave(Canvas canvas, double y) {
    final mid = size.width / 2;
    const w = _waveWidth;
    const a = _waveHeight;
    final starts =
        [for (final o in _beatOffsets) mid + o + _beatWidth * _rPeakAt + _pulseTransit]
            .where((x) => x > 0 && x < size.width)
            .toList()
          ..sort();
    final path = Path()..moveTo(0, y);
    var end = 0.0;
    for (final x in starts) {
      path
        ..lineTo(x, y)
        ..cubicTo(x + 0.06 * w, y, x + 0.1 * w, y - a, x + 0.2 * w, y - a)
        ..cubicTo(x + 0.3 * w, y - a, x + 0.36 * w, y - 0.52 * a, x + 0.44 * w, y - 0.44 * a)
        ..cubicTo(x + 0.48 * w, y - 0.4 * a, x + 0.52 * w, y - 0.54 * a, x + 0.58 * w, y - 0.5 * a)
        ..cubicTo(x + 0.72 * w, y - 0.42 * a, x + 0.86 * w, y, x + w, y);
      end = x + w;
    }
    if (end < size.width) path.lineTo(size.width, y);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _engraved(_palette, light: 0.45, dark: 0.6);
    _writeTrace(
      canvas,
      path,
      Rect.fromLTRB(0, y - a * 2, size.width, y + a),
      _progress.value,
      paint,
      _palette.edge,
    );
  }
}

/// The brand tile on the sign-in screen, sitting on a heartbeat trace that
/// runs the width of the wall, as if the pulse inside the mark carries on
/// across the room. The trace writes itself in once, left to right, when
/// the screen opens.
class LoginPulseHeader extends StatefulWidget {
  final AppPalette palette;
  final Widget tile;
  final double tileSize;

  const LoginPulseHeader({super.key, required this.palette, required this.tile, required this.tileSize});

  @override
  State<LoginPulseHeader> createState() => _LoginPulseHeaderState();
}

class _LoginPulseHeaderState extends State<LoginPulseHeader> with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final CurvedAnimation _progress = CurvedAnimation(parent: _draw, curve: _write);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (Care.reduceMotion(context)) {
      _draw.value = 1;
    } else {
      _draw.forward();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return SizedBox(
      height: widget.tileSize,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) => CustomPaint(
                  painter: _TracePainter(palette: widget.palette, progress: _progress.value, screenWidth: screenWidth),
                ),
              ),
            ),
          ),
          widget.tile,
        ],
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  final AppPalette palette;
  final double progress;
  final double screenWidth;

  _TracePainter({required this.palette, required this.progress, required this.screenWidth});

  @override
  void paint(Canvas canvas, Size size) {
    // The header is centered in a column narrower than the screen; reach
    // out to both screen edges from here.
    final reach = math.max(0.0, (screenWidth - size.width) / 2) + 4;
    final left = -reach;
    final right = size.width + reach;
    final y = size.height / 2;
    final mid = size.width / 2;

    // Flat baseline with a heartbeat either side of the tile, and a further
    // one wherever the wall is wide enough.
    final starts = [for (final o in _beatOffsets) mid + o].where((x) => x > left && x + _beatWidth < right).toList()
      ..sort();
    final path = Path()..moveTo(left, y);
    for (final x in starts) {
      _addBeat(path, x, y);
    }
    path.lineTo(right, y);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _engraved(palette);
    _writeTrace(canvas, path, Rect.fromLTRB(left, -size.height, right, size.height * 2), progress, paint, palette.edge);
  }

  /// P wave, QRS spike, T wave: the shape everyone knows as a heartbeat.
  static void _addBeat(Path path, double x, double y) {
    const points = [
      (0.0, 0.0),
      (0.14, 0.0),
      (0.21, -0.14),
      (0.28, 0.0),
      (0.36, 0.0),
      (0.41, 0.16),
      (_rPeakAt, -1.0),
      (0.57, 0.48),
      (0.63, 0.0),
      (0.72, 0.0),
      (0.81, -0.24),
      (0.9, 0.0),
      (1.0, 0.0),
    ];
    for (final (dx, dy) in points) {
      path.lineTo(x + dx * _beatWidth, y + dy * _beatHeight);
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) =>
      old.progress != progress || old.palette != palette || old.screenWidth != screenWidth;
}

// ---------------------------------------------------------------------------
// Launch sequence
// ---------------------------------------------------------------------------

/// Between sign-in and the first screen: the mark draws itself on the wall,
/// the ring first and then the pulse through it, and lifts away to reveal
/// the app. If the account check is still running, the pulse keeps
/// sweeping like a monitor until it's done. With animations removed, the
/// finished mark simply holds until the app is ready.
///
/// The app is built underneath the mark as soon as it's known, so its first
/// build, its streams connecting and the caregiver's saved theme all land
/// while it's hidden. By the time the mark leaves, the app is already on
/// screen, and the hand-off moves nothing but the mark's own cached layer.
class CareLaunchSequence extends StatefulWidget {
  final AppPalette palette;

  /// Where the app goes next, or null while that's still being decided.
  final Widget? destination;

  const CareLaunchSequence({super.key, required this.palette, required this.destination});

  static const introLength = Duration(milliseconds: 1100);
  static const exitLength = Duration(milliseconds: 650);

  /// After the app first paints underneath, a moment for its first heavy
  /// frames to pass before anything moves.
  static const settleTime = Duration(milliseconds: 250);

  @override
  State<CareLaunchSequence> createState() => _CareLaunchSequenceState();
}

class _CareLaunchSequenceState extends State<CareLaunchSequence> with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _sweep;
  late final AnimationController _exit;
  late final CurvedAnimation _ring;
  late final CurvedAnimation _pulse;
  late final CurvedAnimation _lift;
  late final CurvedAnimation _fade;
  late final Animation<double> _markScale;
  late final Animation<double> _markOpacity;
  late final Animation<double> _appScale;

  bool _started = false;
  bool _reduce = false;

  /// The palette the mark started in. The app's saved theme can load while
  /// the mark is still up, and the mark shouldn't change color mid-motion.
  AppPalette? _markPalette;

  Widget? _app;
  bool _appReady = false;
  bool _done = false;
  Timer? _settle;

  bool get _leaving => _exit.isAnimating || _exit.isCompleted;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: CareLaunchSequence.introLength)
      ..addStatusListener((status) {
        // With animations removed the intro is set straight to its end
        // before the first build, and that path moves on by itself.
        if (status == AnimationStatus.completed && !_reduce && mounted) setState(_maybeLeave);
      });
    _sweep = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _exit = AnimationController(vsync: this, duration: CareLaunchSequence.exitLength)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) setState(() => _done = true);
      });
    _ring = CurvedAnimation(parent: _intro, curve: const Interval(0, 0.62, curve: _settleCurve));
    _pulse = CurvedAnimation(parent: _intro, curve: const Interval(0.3, 1, curve: _settleCurve));
    // The mark lifts on the settle curve; its fade holds a hair, then runs
    // out smoothly, so it's still readable as it starts to rise.
    _lift = CurvedAnimation(parent: _exit, curve: _settleCurve);
    _fade = CurvedAnimation(parent: _exit, curve: const Interval(0.08, 1, curve: Cubic(0.3, 0, 0.2, 1)));
    _markScale = Tween<double>(begin: 1, end: 1.14).animate(_lift);
    _markOpacity = Tween<double>(begin: 1, end: 0).animate(_fade);
    _appScale = Tween<double>(begin: 0.97, end: 1).animate(_lift);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = Care.reduceMotion(context);
    if (!_started) {
      _started = true;
      if (_reduce) {
        _intro.value = 1;
      } else {
        _intro.forward();
      }
    }
    _sync();
  }

  @override
  void didUpdateWidget(CareLaunchSequence oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Mounts the app underneath as soon as it's known. Only ever called
  /// where a build follows.
  void _sync() {
    final destination = widget.destination;
    if (destination != null) {
      final first = _app == null;
      _app = destination;
      if (first) {
        // Ready once it has painted underneath and its first frames have
        // passed.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _settle = Timer(_reduce ? Duration.zero : CareLaunchSequence.settleTime, () {
            if (!mounted) return;
            setState(() {
              _appReady = true;
              _maybeLeave();
            });
          });
        });
      }
    }
    _maybeLeave();
  }

  /// Starts the lift once the mark has drawn and the app is ready beneath
  /// it; until then, keeps the pulse sweeping.
  void _maybeLeave() {
    if (_done || _leaving || !_intro.isCompleted) return;
    if (!_appReady) {
      if (!_reduce && !_sweep.isAnimating) _sweep.repeat();
      return;
    }
    _sweep.stop();
    if (_reduce) {
      _done = true;
    } else {
      _exit.forward();
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _ring.dispose();
    _pulse.dispose();
    _lift.dispose();
    _fade.dispose();
    _intro.dispose();
    _sweep.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    final covered = !_done && !_leaving;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (app != null)
          KeyedSubtree(
            key: const ValueKey('app'),
            // Hidden under the mark: nothing to tap or read until it's
            // revealed. The boundary lets the app's own layer be reused
            // while it settles in.
            child: ExcludeSemantics(
              excluding: covered,
              child: IgnorePointer(
                ignoring: covered,
                child: ScaleTransition(
                  scale: _appScale,
                  child: RepaintBoundary(child: app),
                ),
              ),
            ),
          ),
        if (!_done)
          KeyedSubtree(
            key: const ValueKey('launch'),
            child: IgnorePointer(
              ignoring: _leaving,
              child: FadeTransition(
                opacity: _markOpacity,
                child: ScaleTransition(
                  scale: _markScale,
                  child: RepaintBoundary(child: _launchScreen()),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _launchScreen() {
    final p = _markPalette ??= widget.palette;
    final screen = ColoredBox(
      color: p.canvas,
      child: Semantics(
        label: 'Opening MediWrist',
        liveRegion: true,
        child: ExcludeSemantics(
          child: Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_intro, _sweep]),
              builder: (context, _) => SizedBox.square(
                dimension: 88,
                child: CustomPaint(
                  painter: _LaunchMarkPainter(
                    palette: p,
                    ring: _ring.value,
                    pulse: _pulse.value,
                    sweep: _sweep.isAnimating ? _sweep.value : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Once the mark starts to leave, the status bar follows the app.
    return _leaving ? screen : AnnotatedRegion<SystemUiOverlayStyle>(value: careOverlayStyle(p), child: screen);
  }
}

class _LaunchMarkPainter extends CustomPainter {
  final AppPalette palette;
  final double ring;
  final double pulse;

  /// Position of the monitor sweep along the pulse, 0 to 1, while waiting.
  final double? sweep;

  _LaunchMarkPainter({required this.palette, required this.ring, required this.pulse, required this.sweep});

  @override
  void paint(Canvas canvas, Size size) {
    final ink = palette.zone;

    if (ring > 0) {
      canvas.drawArc(
        mediWristRingRect(size),
        -math.pi / 2,
        2 * math.pi * ring,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = mediWristRingStroke(size)
          ..strokeCap = StrokeCap.round
          ..color = ink,
      );
    }

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = mediWristPulseStroke(size)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final metric = mediWristPulsePath(size).computeMetrics().first;
    final s = sweep;
    if (s == null) {
      if (pulse > 0) canvas.drawPath(metric.extractPath(0, metric.length * pulse), stroke..color = ink);
      return;
    }
    // Waiting: the whole pulse dims and a bright stretch runs along it,
    // like the sweep on a bedside monitor.
    canvas.drawPath(metric.extractPath(0, metric.length), stroke..color = ink.withValues(alpha: 0.35));
    final head = metric.length * s * 1.4;
    final tail = math.max(0.0, head - metric.length * 0.4);
    if (tail < metric.length) {
      canvas.drawPath(metric.extractPath(tail, math.min(head, metric.length)), stroke..color = ink);
    }
  }

  @override
  bool shouldRepaint(_LaunchMarkPainter old) =>
      old.ring != ring || old.pulse != pulse || old.sweep != sweep || old.palette != palette;
}

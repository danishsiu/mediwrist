import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'mediwrist_logo.dart';
import 'theme/mediwrist_theme.dart';

/// The two brand moments outside the caregiver's working screens: the
/// sign-in welcome, and the launch sequence between sign-in and the app.
/// Both are cut into the unit's own body and honor "Remove animations".

/// Heavy start, long soft landing: things settle rather than stop.
const _settleCurve = Cubic(0.32, 0.72, 0, 1);

// ---------------------------------------------------------------------------
// Sign-in welcome
// ---------------------------------------------------------------------------

/// The top of the sign-in screen: the logo on its own, the name, and one
/// line saying what this is, with room around them. It rises in
/// once when the screen opens, the logo first and the words just after,
/// and then holds still. Nothing else on the page moves or is drawn.
class SignInWelcome extends StatefulWidget {
  final AppPalette palette;
  final String line;

  const SignInWelcome({super.key, required this.palette, required this.line});

  @override
  State<SignInWelcome> createState() => _SignInWelcomeState();
}

class _SignInWelcomeState extends State<SignInWelcome> with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final CurvedAnimation _logo = CurvedAnimation(parent: _rise, curve: const Interval(0, 0.75, curve: _settleCurve));
  late final CurvedAnimation _words = CurvedAnimation(
    parent: _rise,
    curve: const Interval(0.18, 1, curve: _settleCurve),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (Mw.reduceMotion(context)) {
      _rise.value = 1;
    } else {
      _rise.forward();
    }
  }

  @override
  void dispose() {
    _logo.dispose();
    _words.dispose();
    _rise.dispose();
    super.dispose();
  }

  Widget _riseIn(Animation<double> t, Widget child) => AnimatedBuilder(
    animation: t,
    builder: (context, child) => Opacity(
      opacity: t.value,
      child: Transform.translate(offset: Offset(0, 16 * (1 - t.value)), child: child),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _riseIn(_logo, const Center(child: MediWristLogo(height: 64))),
        const SizedBox(height: Mw.space4),
        _riseIn(
          _words,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text('MediWrist', textAlign: TextAlign.center, style: text.headlineMedium!.copyWith(color: p.bodyInk)),
              ),
              const SizedBox(height: Mw.space1),
              Text(widget.line, textAlign: TextAlign.center, style: text.bodyMedium!.copyWith(color: p.bodyInkSoft)),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Launch sequence
// ---------------------------------------------------------------------------

/// Between sign-in and the first screen: the logo writes itself onto the
/// body, left to right like a trace, and lifts away to reveal the app. If
/// the account check is still running, a lit stretch keeps sweeping across
/// it like a monitor until it's done. With animations removed, the whole
/// logo simply holds until the app is ready.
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
    _reduce = Mw.reduceMotion(context);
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
      color: p.body,
      child: Semantics(
        label: 'Opening MediWrist',
        liveRegion: true,
        child: ExcludeSemantics(
          child: Center(
            child: AnimatedBuilder(
              animation: Listenable.merge([_intro, _sweep]),
              builder: (context, logo) => ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => _launchMask(
                  bounds,
                  written: _ring.value * 0.5 + _pulse.value * 0.5,
                  sweep: _sweep.isAnimating ? _sweep.value : null,
                ),
                child: logo,
              ),
              child: const MediWristLogo(height: 76),
            ),
          ),
        ),
      ),
    );
    // Once the mark starts to leave, the status bar follows the app.
    return _leaving ? screen : AnnotatedRegion<SystemUiOverlayStyle>(value: mwOverlayStyle(p), child: screen);
  }
}

/// What of the logo shows: everything left of the writing point, with a
/// soft edge, and, while waiting, a lit stretch running across a dimmed
/// logo, like the sweep on a bedside monitor.
Shader _launchMask(Rect bounds, {required double written, required double? sweep}) {
  const edge = 0.18;
  if (sweep == null) {
    final head = -edge + written * (1 + edge);
    return LinearGradient(
      colors: const [Colors.white, Color(0x00FFFFFF)],
      stops: [head.clamp(0.0, 1.0), (head + edge).clamp(0.0, 1.0)],
    ).createShader(bounds);
  }
  const dim = Color(0x59FFFFFF);
  final at = -0.3 + sweep * 1.6;
  return LinearGradient(
    colors: const [dim, dim, Colors.white, dim, dim],
    stops: [0, (at - 0.3).clamp(0.0, 1.0), at.clamp(0.0, 1.0), (at + 0.3).clamp(0.0, 1.0), 1],
  ).createShader(bounds);
}

// Admin console only. The caregiver side moved to the Base Station system in
// lib/theme/ (2026-09-24); these Call Light files were kept here, unchanged, so
// the admin redesign built on them keeps working. Don't import them from caregiver code.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'care_theme.dart';
import '../../mediwrist_logo.dart';
import 'theme_palette.dart';

/// What a lamp is saying. One cause per color: nothing ([off]), a reading
/// in its safe range ([safe]), a reading outside it ([warn]), a fall
/// ([danger]).
enum LampState { off, safe, warn, danger }

extension LampColors on AppPalette {
  Color lampColor(LampState state) => switch (state) {
    LampState.off => lensMilk,
    LampState.safe => safe,
    LampState.warn => warn,
    LampState.danger => danger,
  };

  /// Text color that belongs next to a lamp of this state.
  Color lampInk(LampState state) => switch (state) {
    LampState.off => inkSoft,
    LampState.safe => safeInk,
    LampState.warn => warnInk,
    LampState.danger => dangerInk,
  };
}

/// An enamel plate: the one surface every caregiver screen is built from.
/// Plates sit on the wall, never inside each other.
class Plate extends StatelessWidget {
  final AppPalette palette;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? fill;
  final Color? border;
  final VoidCallback? onTap;

  const Plate({
    super.key,
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.fill,
    this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: Care.plateRadius,
      side: BorderSide(color: border ?? palette.hairline),
    );
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, customBorder: shape, child: content);
    }
    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, shadows: palette.plateShadow),
      child: Material(color: fill ?? palette.plate, shape: shape, clipBehavior: Clip.antiAlias, child: content),
    );
  }
}

/// A small status light: a milky, recessed lens when unlit, a solid
/// colored lens with a glint when lit. A danger lamp can breathe (its
/// lens brightens and dims); everything else holds still.
class Lamp extends StatefulWidget {
  final AppPalette palette;
  final LampState state;
  final double size;
  final bool breathe;

  const Lamp({super.key, required this.palette, required this.state, this.size = 10, this.breathe = false});

  @override
  State<Lamp> createState() => _LampState();
}

class _LampState extends State<Lamp> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: Care.breath);

  bool get _shouldBreathe => widget.breathe && widget.state == LampState.danger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBreath();
  }

  @override
  void didUpdateWidget(Lamp oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncBreath();
  }

  void _syncBreath() {
    if (_shouldBreathe && !Care.reduceMotion(context)) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
      _breath.value = 0.5;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final target = p.lampColor(widget.state);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: target),
        duration: Care.reduceMotion(context) ? Duration.zero : Care.lampFade,
        curve: Curves.easeOut,
        builder: (context, color, _) => AnimatedBuilder(
          animation: _breath,
          builder: (context, _) => CustomPaint(
            size: Size.square(widget.size),
            painter: _LampPainter(
              fill: color ?? target,
              lit: widget.state != LampState.off,
              ring: widget.state == LampState.warn ? p.warnInk : (widget.state == LampState.off ? p.hairline : null),
              pulse: _shouldBreathe ? 0.3 * _breath.value : 0,
              dark: p.isDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _LampPainter extends CustomPainter {
  final Color fill;
  final bool lit;
  final Color? ring;

  /// 0–1 brightening of a breathing lamp. Lit is carried by the lens
  /// itself — no halo spills onto the plate around it.
  final double pulse;
  final bool dark;

  _LampPainter({required this.fill, required this.lit, required this.ring, required this.pulse, required this.dark});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = Color.lerp(fill, Colors.white, pulse)!);
    if (ring != null) {
      canvas.drawCircle(
        c,
        r - 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = ring!,
      );
    }
    if (lit) {
      // The glint on the lens that makes it read as a lamp, not a dot.
      canvas.drawCircle(
        c + Offset(-r * 0.32, -r * 0.32),
        r * 0.28,
        Paint()..color = Colors.white.withValues(alpha: dark ? 0.35 : 0.55),
      );
    }
  }

  @override
  bool shouldRepaint(_LampPainter old) =>
      old.fill != fill || old.lit != lit || old.ring != ring || old.pulse != pulse || old.dark != dark;
}

/// What the status dome shows, in order of urgency.
enum DomeState { waiting, clear, check, fall }

/// The call light over the wearer's door — the signature of the whole
/// app. Unlit milky acrylic while all is well (with a small green
/// presence light once readings are in range), amber when a reading is
/// out of range, red and breathing during a fall.
class StatusDome extends StatefulWidget {
  final AppPalette palette;
  final DomeState state;
  final double width;

  const StatusDome({super.key, required this.palette, required this.state, this.width = 148});

  @override
  State<StatusDome> createState() => _StatusDomeState();
}

class _StatusDomeState extends State<StatusDome> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: Care.breath);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(StatusDome oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.state == DomeState.fall && !Care.reduceMotion(context)) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
      _breath.value = 0.6;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final litColor = switch (widget.state) {
      DomeState.fall => p.danger,
      DomeState.check => p.warn,
      _ => null,
    };
    final duration = Care.reduceMotion(context) ? Duration.zero : Care.lampFade;
    final w = widget.width;
    final domeH = w * 0.46;
    final baseH = math.max(5.0, w * 0.05);

    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: litColor == null ? 0 : 1),
        duration: duration,
        curve: Curves.easeOut,
        builder: (context, lit, _) => TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: litColor ?? p.danger),
          duration: duration,
          builder: (context, color, _) => AnimatedBuilder(
            animation: _breath,
            builder: (context, _) => CustomPaint(
              size: Size(w * 1.14, domeH + baseH),
              painter: _DomePainter(
                palette: p,
                litColor: color ?? p.danger,
                lit: lit,
                breath: _breath.value,
                presence: widget.state == DomeState.clear,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DomePainter extends CustomPainter {
  final AppPalette palette;
  final Color litColor;
  final double lit;
  final double breath;
  final bool presence;

  _DomePainter({
    required this.palette,
    required this.litColor,
    required this.lit,
    required this.breath,
    required this.presence,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final w = size.width / 1.14;
    final inset = (size.width - w) / 2;
    final domeH = w * 0.46;
    final baseH = size.height - domeH;

    final domeRect = Rect.fromLTWH(inset, 0, w, domeH * 2);
    final dome = Path()
      ..moveTo(inset, domeH)
      ..arcTo(domeRect, math.pi, math.pi, false)
      ..close();

    // Unlit acrylic: brightest where the fitting would sit, milkier at
    // the rim.
    final bounds = dome.getBounds();
    canvas.drawPath(
      dome,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 1),
          radius: 1.15,
          colors: [p.plate, p.lensMilk],
        ).createShader(bounds),
    );
    // A lit lens is lit from within — the light stays inside the acrylic;
    // breathing brightens and dims its core rather than haloing the wall.
    if (lit > 0) {
      canvas.drawPath(
        dome,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0, 0.9),
            radius: 1.1,
            colors: [
              Color.lerp(litColor, Colors.white, 0.35 + 0.35 * breath)!.withValues(alpha: lit),
              litColor.withValues(alpha: lit),
            ],
          ).createShader(bounds),
      );
    }

    canvas.drawPath(
      dome,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Color.lerp(p.hairline, Color.lerp(litColor, Colors.black, 0.25), lit)!,
    );

    // Specular glint along the upper-left of the lens.
    final glintRect = domeRect.deflate(w * 0.09);
    canvas.drawArc(
      glintRect,
      math.pi * 1.16,
      math.pi * 0.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.028
        ..color = Colors.white.withValues(alpha: p.isDark ? 0.10 + 0.25 * lit : 0.70),
    );

    // The fitting the dome sits on.
    final base = RRect.fromRectAndRadius(Rect.fromLTWH(0, domeH - 1, size.width, baseH + 1), Radius.circular(baseH));
    canvas.drawRRect(base, Paint()..color = Color.lerp(p.hairline, p.edge, p.isDark ? 0.15 : 0.35)!);

    if (presence) {
      final r = w * 0.036;
      final c = Offset(size.width / 2, domeH - r * 1.9);
      canvas.drawCircle(c, r, Paint()..color = p.safe);
    }
  }

  @override
  bool shouldRepaint(_DomePainter old) =>
      old.palette != palette ||
      old.litColor != litColor ||
      old.lit != lit ||
      old.breath != breath ||
      old.presence != presence;
}

/// A reading placed on its scale: the safe range is a lit strip on the
/// track, the reading a lamp riding on it. Position and width are data —
/// nothing here is drawn for looks.
class RangeScale extends StatelessWidget {
  final AppPalette palette;
  final double? value;
  final double min;
  final double max;
  final double safeMin;
  final double safeMax;
  final LampState state;
  final String semanticLabel;

  const RangeScale({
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
          child: CustomPaint(
            painter: _RangePainter(
              palette: palette,
              value: value,
              min: min,
              max: max,
              safeMin: safeMin,
              safeMax: safeMax,
              state: state,
            ),
          ),
        ),
      ),
    );
  }
}

class _RangePainter extends CustomPainter {
  final AppPalette palette;
  final double? value;
  final double min, max, safeMin, safeMax;
  final LampState state;

  _RangePainter({
    required this.palette,
    required this.value,
    required this.min,
    required this.max,
    required this.safeMin,
    required this.safeMax,
    required this.state,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    const trackH = 8.0;
    const markerR = 7.0;
    // Keep the marker's full circle inside the canvas at either end.
    final left = markerR;
    final span = size.width - markerR * 2;
    double x(double v) => left + span * ((v - min) / (max - min)).clamp(0.0, 1.0);
    final cy = size.height / 2;

    final track = RRect.fromLTRBR(0, cy - trackH / 2, size.width, cy + trackH / 2, const Radius.circular(trackH / 2));
    canvas.drawRRect(track, Paint()..color = p.sunk);

    final band = RRect.fromLTRBR(
      x(safeMin),
      cy - trackH / 2,
      x(safeMax),
      cy + trackH / 2,
      const Radius.circular(trackH / 2),
    );
    canvas.drawRRect(band, Paint()..color = p.safeWash);
    canvas.drawRRect(
      band,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = p.safe.withValues(alpha: p.isDark ? 0.55 : 0.6),
    );

    final v = value;
    if (v == null) return;
    final c = Offset(x(v), cy);
    final lamp = state == LampState.off ? p.edge : p.lampColor(state);
    canvas.drawCircle(c, markerR + 2, Paint()..color = p.plate);
    canvas.drawCircle(c, markerR, Paint()..color = lamp);
    if (state == LampState.warn) {
      canvas.drawCircle(
        c,
        markerR - 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = p.warnInk,
      );
    }
    canvas.drawCircle(c + const Offset(-2.2, -2.2), 2, Paint()..color = Colors.white.withValues(alpha: 0.55));
  }

  @override
  bool shouldRepaint(_RangePainter old) =>
      old.palette != palette ||
      old.value != value ||
      old.min != min ||
      old.max != max ||
      old.safeMin != safeMin ||
      old.safeMax != safeMax ||
      old.state != state;
}

/// A row of lamps whose lit count is the reading — the battery
/// gauge on the Device tab.
class LampBank extends StatelessWidget {
  final AppPalette palette;
  final int lit;
  final int count;
  final LampState state;

  const LampBank({super.key, required this.palette, required this.lit, required this.state, this.count = 5});

  @override
  Widget build(BuildContext context) {
    // The same lamps as everywhere else in the app, in a row: one lens per
    // fifth of charge, lit or milky.
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Lamp(palette: palette, state: i < lit ? state : LampState.off, size: 18),
          ],
        ],
      ),
    );
  }
}

/// A group label above a plate, in the list-subheader role and the ward
/// color — like the section names on a ward sign. More room above it than
/// below, so it clearly belongs to what follows.
class SectionHeader extends StatelessWidget {
  final AppPalette palette;
  final String text;
  final Widget? trailing;

  const SectionHeader(this.text, {super.key, required this.palette, this.trailing});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall!.copyWith(color: palette.zone);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32),
        child: Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: Text(text, style: style)),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Nothing to show yet: an unlit dome, a plain-language title and what
/// will make the space fill in.
class EmptyNotice extends StatelessWidget {
  final AppPalette palette;
  final String title;
  final String message;

  const EmptyNotice({super.key, required this.palette, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Plate(
      palette: palette,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
      child: Column(
        children: [
          StatusDome(palette: palette, state: DomeState.waiting, width: 84),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: text.titleMedium),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
        ],
      ),
    );
  }
}

/// What a loading placeholder outlines: a list of rows (alerts, the
/// wristband, the profile) or the trend chart.
enum LoadingShape { rows, chart }

/// Stream data hasn't arrived yet. A quiet outline of what's coming, in
/// the recessed tone of a range track: never an empty state, so a slow
/// connection doesn't read as "no alerts" or "no readings", and never a
/// spinner, which reads as something stuck. The outline breathes on the
/// lamp's slow cycle; with animations removed it simply holds.
class LoadingNotice extends StatefulWidget {
  final AppPalette palette;
  final String label;
  final LoadingShape shape;

  const LoadingNotice({super.key, required this.palette, required this.label, this.shape = LoadingShape.rows});

  @override
  State<LoadingNotice> createState() => _LoadingNoticeState();
}

class _LoadingNoticeState extends State<LoadingNotice> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: Care.breath, value: 1);
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.45,
    end: 1,
  ).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Care.reduceMotion(context)) {
      _breath
        ..stop()
        ..value = 1;
    } else if (!_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    Widget bar(double widthFactor, double height) => FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(color: p.sunk, borderRadius: BorderRadius.circular(height / 2)),
      ),
    );

    final outline = switch (widget.shape) {
      // Lamp, headline and a shorter detail line, like an alert or a
      // wristband row.
      LoadingShape.rows => Column(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 22),
            Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: p.sunk, shape: BoxShape.circle),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [bar(i == 1 ? 0.5 : 0.66, 14), const SizedBox(height: 8), bar(0.36, 12)],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      // Caption, the plot and the three summary figures under it.
      LoadingShape.chart => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(0.44, 14),
          const SizedBox(height: 18),
          Container(
            height: 180,
            decoration: BoxDecoration(color: p.sunk, borderRadius: Care.controlRadius),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [bar(0.7, 12), const SizedBox(height: 8), bar(0.5, 20)],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    };

    // On a plate, so it reads the same over the ward band as on the wall.
    return Plate(
      palette: p,
      padding: const EdgeInsets.all(20),
      child: Semantics(
        label: widget.label,
        child: ExcludeSemantics(
          child: FadeTransition(opacity: _opacity, child: outline),
        ),
      ),
    );
  }
}

/// The moment between sign-in and the first screen, while the account is
/// checked. The brand tile on the wall with a slim bar in the ward color,
/// so the wait reads as the app opening rather than something stuck.
class CareHoldingScreen extends StatelessWidget {
  final AppPalette palette;

  const CareHoldingScreen({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: careOverlayStyle(p),
      child: Scaffold(
        backgroundColor: p.canvas,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Care.gutter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MediWristTile(size: 64, color: p.zone, glyphColor: p.onZone),
                const SizedBox(height: 20),
                Text('Opening MediWrist…', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                SizedBox(
                  width: 96,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(minHeight: 4, color: p.zone, backgroundColor: p.sunk),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The lower stripe of the ward band: it carries the top bar's color on
/// behind the first plate of every tab, and scrolls away with the content.
/// It lives behind the tab switcher rather than inside each tab, so
/// changing tabs cross-fades the content over a steady band instead of
/// flashing it.
class WardBackdrop extends StatefulWidget {
  final AppPalette palette;

  /// Changes whenever a different tab is shown; a new tab starts
  /// unscrolled, so the stripe returns to full depth.
  final Object resetKey;
  final Widget child;

  static const double extent = 96;

  const WardBackdrop({super.key, required this.palette, required this.resetKey, required this.child});

  @override
  State<WardBackdrop> createState() => _WardBackdropState();
}

class _WardBackdropState extends State<WardBackdrop> {
  final _offset = ValueNotifier<double>(0);

  @override
  void didUpdateWidget(WardBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey) _offset.value = 0;
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      // Only the tab's own page scroll moves the stripe — not a text
      // field's horizontal scroll nested inside it.
      onNotification: (n) {
        if (n.depth == 0 && n.metrics.axis == Axis.vertical) _offset.value = n.metrics.pixels;
        return false;
      },
      child: Stack(
        children: [
          ValueListenableBuilder<double>(
            valueListenable: _offset,
            builder: (context, offset, _) => Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: (WardBackdrop.extent - offset).clamp(0.0, WardBackdrop.extent),
              child: ColoredBox(color: widget.palette.band),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Crossfades a figure when its value changes, so a live update reads as
/// the reading changing rather than the screen flickering.
class FigureSwitcher extends StatelessWidget {
  final String text;
  final TextStyle style;

  const FigureSwitcher({super.key, required this.text, required this.style});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Care.reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 220),
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
      child: Text(text, key: ValueKey(text), style: style, maxLines: 1, softWrap: false),
    );
  }
}

/// The caregiver home's top bar: the ward tab (a shortcut to Profile, the
/// tab farthest from the thumb), the page name, and log out.
class CareTopBar extends StatelessWidget implements PreferredSizeWidget {
  final AppPalette palette;
  final String title;
  final VoidCallback onOpenProfile;
  final VoidCallback onLogout;

  const CareTopBar({
    super.key,
    required this.palette,
    required this.title,
    required this.onOpenProfile,
    required this.onLogout,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final reduce = Care.reduceMotion(context);
    return AppBar(
      toolbarHeight: 64,
      leadingWidth: 68,
      leading: Center(
        child: Tooltip(
          message: 'Open profile',
          child: InkWell(
            onTap: onOpenProfile,
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: 48,
              // The one solid brand moment on the pale day band; by night,
              // inverted to a pale tile on the deep band, like the symbol
              // plate on a lit ward sign.
              child: Center(
                child: MediWristTile(
                  size: 36,
                  color: palette.isDark ? palette.onBand : palette.zone,
                  glyphColor: palette.isDark ? palette.band : palette.onZone,
                ),
              ),
            ),
          ),
        ),
      ),
      titleSpacing: 2,
      title: AnimatedSwitcher(
        duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.centerLeft, children: [...previous, ?current]),
        child: Semantics(
          key: ValueKey(title),
          header: true,
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
      actions: [
        IconButton(tooltip: 'Log out', onPressed: onLogout, icon: const Icon(Icons.logout_rounded)),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// The docked Material navigation bar. Labels always show — an unlabeled
/// icon is a guess — and the Alerts lamp lights during a fall so the
/// emergency is visible from every tab.
class CareNavigationBar extends StatelessWidget {
  final AppPalette palette;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool alertLit;

  const CareNavigationBar({
    super.key,
    required this.palette,
    required this.selectedIndex,
    required this.onSelected,
    this.alertLit = false,
  });

  static const labels = ['Vitals', 'Trends', 'Alerts', 'Device', 'Profile'];

  @override
  Widget build(BuildContext context) {
    Widget alertIcon(IconData icon) => Semantics(
      label: alertLit ? 'Fall alert, needs attention' : null,
      child: Badge(isLabelVisible: alertLit, smallSize: 10, backgroundColor: palette.danger, child: Icon(icon)),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.plate,
        border: Border(top: BorderSide(color: palette.hairline)),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        animationDuration: Care.reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 400),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.monitor_heart_outlined),
            selectedIcon: const Icon(Icons.monitor_heart),
            label: labels[0],
          ),
          NavigationDestination(icon: const Icon(Icons.show_chart_rounded), label: labels[1]),
          NavigationDestination(
            icon: alertIcon(Icons.notifications_none_rounded),
            selectedIcon: alertIcon(Icons.notifications_rounded),
            label: labels[2],
          ),
          NavigationDestination(
            icon: const Icon(Icons.watch_outlined),
            selectedIcon: const Icon(Icons.watch),
            label: labels[3],
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: labels[4],
          ),
        ],
      ),
    );
  }
}

/// Material fade-through between tabs: the outgoing tab fades, the
/// incoming one fades in while settling from a hair smaller. Only the
/// visible tab is ever built.
class CareTabSwitcher extends StatelessWidget {
  final int index;
  final Widget child;

  const CareTabSwitcher({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final reduce = Care.reduceMotion(context);
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : Care.fadeThrough,
      reverseDuration: reduce ? Duration.zero : const Duration(milliseconds: 120),
      switchInCurve: Easing.emphasizedDecelerate,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: Tween<double>(begin: 0.98, end: 1).animate(animation), child: child),
      ),
      child: KeyedSubtree(key: ValueKey<int>(index), child: child),
    );
  }
}

/// The two responses to a fall, stacked full width within thumb reach:
/// call the wearer (the red call button) or mark them safe (the green
/// reset that puts the lamp out). Each shows its own progress so a slow
/// call or network write never reads as a dead button.
class EmergencyActions extends StatelessWidget {
  final AppPalette palette;
  final String callLabel;
  final bool calling;
  final bool clearing;
  final VoidCallback? onCall;
  final VoidCallback? onMarkSafe;

  const EmergencyActions({
    super.key,
    required this.palette,
    required this.onCall,
    required this.onMarkSafe,
    this.callLabel = 'Call patient',
    this.calling = false,
    this.clearing = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    Widget progress(Color color) =>
        SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: color));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: calling ? null : onCall,
          style: FilledButton.styleFrom(
            backgroundColor: p.dangerFill,
            foregroundColor: Colors.white,
            disabledBackgroundColor: p.dangerFill.withValues(alpha: 0.72),
            disabledForegroundColor: Colors.white,
          ),
          icon: calling ? progress(Colors.white) : const Icon(Icons.call_rounded),
          label: Text(calling ? 'Calling…' : callLabel),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: clearing ? null : onMarkSafe,
          style: FilledButton.styleFrom(
            backgroundColor: p.safeWash,
            foregroundColor: p.safeInk,
            disabledBackgroundColor: p.safeWash,
            disabledForegroundColor: p.safeInk,
            side: BorderSide(color: p.safe.withValues(alpha: 0.7)),
          ),
          icon: clearing ? progress(p.safeInk) : const Icon(Icons.check_circle_outline_rounded),
          label: Text(clearing ? 'Clearing…' : 'Mark as safe'),
        ),
      ],
    );
  }
}

enum SnackTone { info, error }

/// Transient feedback. Errors take the emergency red so they're never
/// mistaken for a confirmation; everything else uses the ink bar.
void showCareSnack(
  BuildContext context,
  AppPalette palette,
  String message, {
  SnackTone tone = SnackTone.info,
  SnackBarAction? action,
  Duration duration = const Duration(seconds: 4),
}) {
  final error = tone == SnackTone.error;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message, style: TextStyle(color: error ? Colors.white : palette.plate)),
      backgroundColor: error ? palette.dangerFill : palette.ink,
      action: action,
      duration: duration,
    ),
  );
}

/// Asks before logging out. Logging out also stops this phone's background
/// fall monitoring, so neither the top bar's icon nor Profile's row may do
/// it on a single stray tap. Returns true when the caregiver confirms.
Future<bool> confirmCareLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text("You’ll need to sign in again to see the patient’s vitals."),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
      ],
    ),
  );
  return confirmed == true;
}

/// Asks before clearing the acknowledged alert history, which can't be
/// brought back. Returns true when the caregiver confirms.
Future<bool> confirmCareClearAlerts(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Clear acknowledged alerts?'),
      content: const Text(
        'They’ll be removed from the alert log for good. Alerts that still need attention stay.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
      ],
    ),
  );
  return confirmed == true;
}

/// Formats an event time for a caregiver scanning a log: "Today, 10:32 AM",
/// "Yesterday, 9:14 PM", then "17 Sep, 9:14 PM".
String careEventTime(int ms, {DateTime? now}) {
  final t = DateTime.fromMillisecondsSinceEpoch(ms);
  final today = now ?? DateTime.now();
  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final clock = '$hour12:${t.minute.toString().padLeft(2, '0')} ${t.hour >= 12 ? 'PM' : 'AM'}';
  final d = DateTime(t.year, t.month, t.day);
  final days = DateTime(today.year, today.month, today.day).difference(d).inDays;
  if (days == 0) return 'Today, $clock';
  if (days == 1) return 'Yesterday, $clock';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]}, $clock';
}

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../device_link.dart';
import '../theme/mediwrist_theme.dart';
import '../vitals_service.dart';

/// Live vitals: the caregiver's first screen and the whole promise of the
/// app in one view. The status panel says whether the wearer is OK and how
/// fresh that is; each reading then has its own window on its safe range;
/// motion closes the face. Each reading's window opens its trend.
///
/// The whole face fits on one screen: the status ring gives up size (never
/// below a legible minimum) until everything else fits, so nothing needs a
/// scroll on an ordinary phone at an ordinary text size. Past that it
/// scrolls as usual.
///
/// Pure presentation: HomeScreen owns the streams and the actions and
/// passes their current values in. The only state here is the ring's
/// fitted size.
class MonitorView extends StatefulWidget {
  final AppPalette palette;
  final CurrentVitals vitals;
  final VitalThresholds thresholds;

  /// When the last reading arrived, already formatted by HomeScreen
  /// ("9:36 AM", or with the day when it's older).
  final String lastUpdated;

  /// The latest reading is too old to judge the wearer on (see
  /// `readingIsStale`). The figures stay, marked as not current.
  final bool stale;

  /// What the footer says about the wristband's link (see `deviceLink`).
  final DeviceLink link;
  final bool contacting;
  final bool resetting;
  final VoidCallback onCallPatient;
  final VoidCallback onMarkSafe;

  /// Opens Trends on one reading: 0 for heart rate, 1 for blood oxygen.
  /// Without it the reading windows don't respond to a tap.
  final ValueChanged<int>? onOpenTrend;

  const MonitorView({
    super.key,
    required this.palette,
    required this.vitals,
    required this.thresholds,
    required this.lastUpdated,
    this.stale = false,
    this.link = DeviceLink.connected,
    required this.contacting,
    required this.resetting,
    required this.onCallPatient,
    required this.onMarkSafe,
    this.onOpenTrend,
  });

  @override
  State<MonitorView> createState() => _MonitorViewState();
}

class _MonitorViewState extends State<MonitorView> {
  static const double _largestRing = 136;
  static const double _smallestRing = 72;

  /// The Call key takes the ring's place during a fall, and stays large
  /// enough to hit without looking.
  static const double _smallestCallKey = 112;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(Mw.gutter, Mw.space2, Mw.gutter, Mw.space3);

  final GlobalKey _face = GlobalKey();

  /// The ring's diameter, as last fitted to the screen.
  double _ring = _largestRing;

  AppPalette get palette => widget.palette;
  CurrentVitals get vitals => widget.vitals;
  VitalThresholds get thresholds => widget.thresholds;
  String get lastUpdated => widget.lastUpdated;
  bool get contacting => widget.contacting;
  bool get resetting => widget.resetting;
  VoidCallback get onCallPatient => widget.onCallPatient;
  VoidCallback get onMarkSafe => widget.onMarkSafe;
  ValueChanged<int>? get onOpenTrend => widget.onOpenTrend;

  /// After a frame is laid out, gives the ring whatever the rest of the face
  /// leaves of the screen. The face grows with the ring one for one (or by
  /// the text scale, when the Call key stands in for it), so one correction
  /// lands it.
  void _fit(double viewport) {
    if (!mounted) return;
    final box = _face.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !viewport.isFinite) return;
    final overflow = box.size.height + _padding.vertical - viewport;
    final growth = _ringState == RingState.fall ? MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3) : 1.0;
    final fitted = (_ring - overflow / growth).clamp(_smallestRing, _largestRing);
    if ((fitted - _ring).abs() > 0.5) setState(() => _ring = fitted);
  }

  /// Same rule HomeScreen uses before raising threshold alerts: both
  /// readings at zero means the wristband hasn't reported yet, not that
  /// the wearer's heart has stopped.
  bool get _hasReading => !(vitals.heartRate == 0 && vitals.spo2 == 0);

  /// A reading the screen may judge the wearer on: there is one, and it's
  /// current.
  bool get _judged => _hasReading && !widget.stale;

  bool get _hrOut => vitals.heartRate < thresholds.minHeartRate || vitals.heartRate > thresholds.maxHeartRate;

  bool get _spo2Out => vitals.spo2 < thresholds.minSpo2;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final state = _ringState;
    final fall = state == RingState.fall;
    return LayoutBuilder(
      builder: (context, viewport) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _fit(viewport.maxHeight));
        return SingleChildScrollView(
          padding: _padding,
          child: Column(
            key: _face,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MwStatusPanel(
                palette: p,
                state: state,
                headline: _headline,
                detail: _detail,
                // During a fall the ring becomes the red Call key: what is wrong
                // and what to do about it are the same object.
                ringSize: _ring,
                lead: fall
                    ? MwCallKey(
                        palette: p,
                        busy: contacting,
                        onPressed: onCallPatient,
                        size: math.max(_ring, _smallestCallKey),
                      )
                    : null,
                // A stale panel already says when the last reading came.
                footer: _StatusFooter(palette: p, link: widget.link, updated: _judged ? lastUpdated : null),
                child: fall
                    ? MwEmergencyKeys(
                        palette: p,
                        showCall: false,
                        calling: contacting,
                        clearing: resetting,
                        onCall: onCallPatient,
                        onMarkSafe: onMarkSafe,
                      )
                    : null,
              ),
              const SizedBox(height: Mw.stackGap),
              _ReadingPair(heart: _heartReading(), oxygen: _oxygenReading()),
              const SizedBox(height: Mw.stackGap),
              _MotionWindow(palette: p, vitals: vitals, hasReading: _hasReading, stale: widget.stale),
            ],
          ),
        );
      },
    );
  }

  RingState get _ringState {
    if (vitals.isDanger) return RingState.fall;
    // An old reading can't say the wearer is fine now, nor that they aren't.
    if (!_judged) return RingState.waiting;
    if (_hrOut || _spo2Out) return RingState.check;
    return RingState.clear;
  }

  String get _headline => switch (_ringState) {
    RingState.fall => 'Fall Detected',
    RingState.waiting => _hasReading ? 'No Recent Readings' : 'No Readings Yet',
    // The same words the Alerts tab uses for the same reading.
    RingState.check =>
      _hrOut && _spo2Out
          ? 'Check Both Readings'
          : (_hrOut
                ? (vitals.heartRate > thresholds.maxHeartRate ? 'Heart Rate High' : 'Heart Rate Low')
                : 'Blood Oxygen Low'),
    RingState.clear => 'All Clear',
  };

  /// The muted line under the headline: what it rests on. How fresh it is
  /// sits in the panel's footer, beside the connection.
  String get _detail => switch (_ringState) {
    RingState.clear => 'Readings in range, no fall detected',
    RingState.check => 'Outside the safe range',
    RingState.fall => 'The wristband detected a possible fall',
    RingState.waiting =>
      _hasReading
          ? 'Last reading $lastUpdated. Check the wristband is on and charged.'
          : 'Readings appear here as soon as the wristband sends them.',
  };

  Widget _heartReading() {
    final hr = vitals.heartRate.toDouble();
    final lo = thresholds.minHeartRate.toDouble();
    final hi = thresholds.maxHeartRate.toDouble();
    final pad = (hi - lo) * 0.45;
    final state = !_judged ? LedState.off : (_hrOut ? LedState.warn : LedState.safe);
    // Short enough that both windows' status lines hold one line side by
    // side; the range line under it says which range.
    final status = !_hasReading
        ? 'No reading yet'
        : widget.stale
        ? 'Not current'
        : vitals.heartRate > thresholds.maxHeartRate
        ? 'Above range'
        : (vitals.heartRate < thresholds.minHeartRate ? 'Below range' : 'In range');
    return MwReadingWindow(
      palette: palette,
      icon: Icons.favorite_border_rounded,
      title: 'Heart Rate',
      value: _hasReading ? '${vitals.heartRate}' : MwReadingWindow.placeholder,
      unit: 'bpm',
      state: state,
      status: status,
      range: 'Safe ${thresholds.minHeartRate}–${thresholds.maxHeartRate} bpm',
      scale: MwRangeGroove(
        palette: palette,
        value: _hasReading ? hr : null,
        min: math.min(lo - pad, hr - 5),
        max: math.max(hi + pad, hr + 5),
        safeMin: lo,
        safeMax: hi,
        state: state,
        semanticLabel: _hasReading
            ? 'Heart rate ${vitals.heartRate} beats per minute. $status of '
                  '${thresholds.minHeartRate} to ${thresholds.maxHeartRate}.'
            : 'Heart rate: no reading yet.',
      ),
      onTap: onOpenTrend == null ? null : () => onOpenTrend!(0),
    );
  }

  Widget _oxygenReading() {
    final spo2 = vitals.spo2.toDouble();
    final lo = thresholds.minSpo2.toDouble();
    final state = !_judged ? LedState.off : (_spo2Out ? LedState.warn : LedState.safe);
    final status = !_hasReading
        ? 'No reading yet'
        : (widget.stale ? 'Not current' : (_spo2Out ? 'Below range' : 'In range'));
    return MwReadingWindow(
      palette: palette,
      icon: Icons.water_drop_outlined,
      title: 'Blood Oxygen',
      value: _hasReading ? '${vitals.spo2}' : MwReadingWindow.placeholder,
      unit: '%',
      state: state,
      status: status,
      range: 'Safe ${thresholds.minSpo2}% and above',
      scale: MwRangeGroove(
        palette: palette,
        value: _hasReading ? spo2 : null,
        min: math.min(lo - 10, spo2 - 2),
        max: math.max(100, spo2),
        safeMin: lo,
        safeMax: 100,
        state: state,
        semanticLabel: _hasReading
            ? 'Blood oxygen ${vitals.spo2} percent. $status. Safe ${thresholds.minSpo2} percent and above.'
            : 'Blood oxygen: no reading yet.',
      ),
      onTap: onOpenTrend == null ? null : () => onOpenTrend!(1),
    );
  }
}

/// The foot of the status panel: the one connection indicator on the
/// screen, and how fresh the reading is. Connected keeps the exact words
/// the caregiver asked for.
class _StatusFooter extends StatelessWidget {
  final AppPalette palette;
  final DeviceLink link;

  /// Null before the first reading, when there is no time to give.
  final String? updated;

  const _StatusFooter({required this.palette, required this.link, required this.updated});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (state, words) = switch (link) {
      DeviceLink.connected => (LedState.safe, 'Connected to Device'),
      DeviceLink.disconnected => (LedState.off, 'Wristband not connected'),
      DeviceLink.silent => (LedState.off, 'Waiting for the wristband'),
    };
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Mw.space4,
      runSpacing: Mw.space1,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MwLed(palette: palette, state: state, size: 9),
            const SizedBox(width: Mw.space2),
            Flexible(child: Text(words, style: text.labelMedium)),
          ],
        ),
        if (updated case final time?) Text('Updated $time', style: text.bodySmall),
      ],
    );
  }
}

/// Heart rate and blood oxygen side by side while each keeps room for a
/// three-digit figure at the current text size, stacked otherwise. Equal
/// heights, so the pair reads as one row of windows.
class _ReadingPair extends StatelessWidget {
  final Widget heart;
  final Widget oxygen;

  const _ReadingPair({required this.heart, required this.oxygen});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        if (constraints.maxWidth / scale < 300) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heart,
              const SizedBox(height: Mw.stackGap),
              oxygen,
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: heart),
              const SizedBox(width: Mw.stackGap),
              Expanded(child: oxygen),
            ],
          ),
        );
      },
    );
  }
}

/// Motion across the foot of the face: its legend, what it means beside an
/// indicator, and the value set to the right like a monitor's label.
class _MotionWindow extends StatelessWidget {
  final AppPalette palette;
  final CurrentVitals vitals;
  final bool hasReading;
  final bool stale;

  const _MotionWindow({required this.palette, required this.vitals, required this.hasReading, required this.stale});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    // deviceStatus is the authoritative fall signal; motionStatus is a
    // separate hardware field that can lag behind it, so a fall always
    // wins here.
    final fall = vitals.isDanger;
    final state = fall ? LedState.danger : (hasReading && !stale ? LedState.safe : LedState.off);
    final value = hasReading ? vitals.motionStatus : MwReadingWindow.placeholder;
    final status = fall
        ? 'Fall alert active'
        : (!hasReading ? 'No reading yet' : (stale ? 'Not current' : 'No fall detected'));

    final valueText = ExcludeSemantics(
      excluding: value == MwReadingWindow.placeholder,
      child: Text(value, style: MwType.figure(p, size: 22, color: fall ? p.dangerInk : p.ink)),
    );
    // Words in the status ink; the connection light in the panel above is
    // the one indicator light on this screen.
    final statusLine = Text(status, style: text.labelMedium!.copyWith(color: p.ledInk(state)));
    final legend = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MwStrokeGlyph(kind: MwGlyphKind.motion, size: Mw.legendIcon + 2, color: p.inkSoft),
        const SizedBox(width: Mw.space2),
        Text('Motion', style: text.titleSmall),
      ],
    );

    return MwWindow(
      palette: p,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          // Past a large font setting there is no room for the value beside
          // the legend; it moves under it rather than breaking mid-word.
          // During a fall the panel above already says "Fall Detected" in
          // red; here the status line is enough, so it isn't said a third
          // time.
          if (fall) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [legend, const SizedBox(height: Mw.space2), statusLine],
            );
          }
          if (constraints.maxWidth / scale < 280) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                legend,
                const SizedBox(height: Mw.space2),
                valueText,
                const SizedBox(height: Mw.space2),
                statusLine,
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    legend,
                    const SizedBox(height: Mw.space2),
                    statusLine,
                  ],
                ),
              ),
              const SizedBox(width: Mw.space3),
              // The value keeps its own width up to a little over half the
              // row, so "Fall Detected" holds one line.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.55),
                child: valueText,
              ),
            ],
          );
        },
      ),
    );
  }
}

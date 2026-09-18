import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../care_theme.dart';
import '../care_widgets.dart';
import '../theme_palette.dart';
import '../vitals_service.dart';

/// Live vitals — the caregiver's first screen and the whole promise of the
/// app in one view: the call light says whether the wearer is OK, then two
/// readings sit on their safe ranges, then motion.
///
/// Pure presentation: HomeScreen owns the streams and the actions and
/// passes their current values in.
class MonitorView extends StatelessWidget {
  final AppPalette palette;
  final CurrentVitals vitals;
  final VitalThresholds thresholds;

  /// Clock time of the last reading, already formatted by HomeScreen.
  final String lastUpdated;
  final bool contacting;
  final bool resetting;
  final VoidCallback onCallPatient;
  final VoidCallback onMarkSafe;

  const MonitorView({
    super.key,
    required this.palette,
    required this.vitals,
    required this.thresholds,
    required this.lastUpdated,
    required this.contacting,
    required this.resetting,
    required this.onCallPatient,
    required this.onMarkSafe,
  });

  /// Same rule HomeScreen uses before raising threshold alerts: both
  /// readings at zero means the wristband hasn't reported yet, not that
  /// the wearer's heart has stopped.
  bool get _hasReading => !(vitals.heartRate == 0 && vitals.spo2 == 0);

  bool get _hrOut => vitals.heartRate < thresholds.minHeartRate || vitals.heartRate > thresholds.maxHeartRate;

  bool get _spo2Out => vitals.spo2 < thresholds.minSpo2;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SingleChildScrollView(
      padding: Care.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _ConnectionChip(palette: p),
          ),
          const SizedBox(height: Care.stackGap),
          _StatusDoor(
            palette: p,
            state: _domeState,
            headline: _headline,
            updatedAt: _hasReading || vitals.isDanger ? lastUpdated : null,
            contacting: contacting,
            resetting: resetting,
            onCallPatient: onCallPatient,
            onMarkSafe: onMarkSafe,
          ),
          const SizedBox(height: Care.stackGap),
          LayoutBuilder(
            builder: (context, constraints) {
              final heart = _heartReadout();
              final oxygen = _oxygenReadout();
              // Side by side only while each plate keeps room for a
              // three-digit reading at the current text size; otherwise
              // stack them rather than shrink the numbers.
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final twoUp = constraints.maxWidth / scale >= 300;
              if (!twoUp) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    heart,
                    const SizedBox(height: Care.stackGap),
                    oxygen,
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: heart),
                    const SizedBox(width: Care.stackGap),
                    Expanded(child: oxygen),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: Care.stackGap),
          _MotionPlate(palette: p, vitals: vitals, hasReading: _hasReading),
        ],
      ),
    );
  }

  DomeState get _domeState {
    if (vitals.isDanger) return DomeState.fall;
    if (!_hasReading) return DomeState.waiting;
    if (_hrOut || _spo2Out) return DomeState.check;
    return DomeState.clear;
  }

  String get _headline => switch (_domeState) {
    DomeState.fall => 'Fall detected',
    DomeState.waiting => 'No readings yet',
    // The same words the Alerts tab uses for the same reading.
    DomeState.check =>
      _hrOut && _spo2Out
          ? 'Check both readings'
          : (_hrOut
                ? (vitals.heartRate > thresholds.maxHeartRate ? 'Heart rate high' : 'Heart rate low')
                : 'Blood oxygen low'),
    DomeState.clear => 'All clear',
  };

  Widget _heartReadout() {
    final hr = vitals.heartRate.toDouble();
    final lo = thresholds.minHeartRate.toDouble();
    final hi = thresholds.maxHeartRate.toDouble();
    final pad = (hi - lo) * 0.45;
    final state = !_hasReading ? LampState.off : (_hrOut ? LampState.warn : LampState.safe);
    final status = !_hasReading
        ? 'No reading yet'
        : vitals.heartRate > thresholds.maxHeartRate
        ? 'Above safe range'
        : (vitals.heartRate < thresholds.minHeartRate ? 'Below safe range' : 'In safe range');
    return _Readout(
      palette: palette,
      title: 'Heart rate',
      value: _hasReading ? '${vitals.heartRate}' : '--',
      unit: 'bpm',
      state: state,
      status: status,
      range: 'Safe ${thresholds.minHeartRate}–${thresholds.maxHeartRate} bpm',
      scale: RangeScale(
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
    );
  }

  Widget _oxygenReadout() {
    final spo2 = vitals.spo2.toDouble();
    final lo = thresholds.minSpo2.toDouble();
    final state = !_hasReading ? LampState.off : (_spo2Out ? LampState.warn : LampState.safe);
    final status = !_hasReading ? 'No reading yet' : (_spo2Out ? 'Below safe range' : 'In safe range');
    return _Readout(
      palette: palette,
      title: 'Blood oxygen',
      value: _hasReading ? '${vitals.spo2}' : '--',
      unit: '%',
      state: state,
      status: status,
      range: 'Safe ${thresholds.minSpo2}% and above',
      scale: RangeScale(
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
    );
  }
}

/// Kept word for word at the caregiver's request.
class _ConnectionChip extends StatelessWidget {
  final AppPalette palette;
  const _ConnectionChip({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.plate,
        borderRadius: Care.controlRadius,
        border: Border.all(color: p.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Lamp(palette: p, state: LampState.safe, size: 9),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Connected to Device',
                style: Theme.of(context).textTheme.labelMedium!.copyWith(color: p.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The door the call light hangs over. During a fall it becomes the
/// emergency itself — red wash, breathing dome, and the two responses —
/// so nothing else on the screen competes with it.
class _StatusDoor extends StatelessWidget {
  final AppPalette palette;
  final DomeState state;
  final String headline;

  /// Clock time of the last reading, or null before the first one.
  final String? updatedAt;
  final bool contacting;
  final bool resetting;
  final VoidCallback onCallPatient;
  final VoidCallback onMarkSafe;

  const _StatusDoor({
    required this.palette,
    required this.state,
    required this.headline,
    required this.updatedAt,
    required this.contacting,
    required this.resetting,
    required this.onCallPatient,
    required this.onMarkSafe,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final fall = state == DomeState.fall;
    final headlineColor = switch (state) {
      DomeState.fall => p.dangerInk,
      DomeState.check => p.warnInk,
      _ => p.ink,
    };

    return AnimatedContainer(
      duration: Care.reduceMotion(context) ? Duration.zero : Care.lampFade,
      decoration: ShapeDecoration(
        color: fall ? p.dangerWash : p.plate,
        shadows: p.plateShadow,
        shape: RoundedRectangleBorder(
          borderRadius: Care.plateRadius,
          side: BorderSide(color: fall ? p.danger.withValues(alpha: 0.45) : p.hairline),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        children: [
          StatusDome(palette: p, state: state, width: 132),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(
              headline,
              textAlign: TextAlign.center,
              style: text.headlineMedium!.copyWith(color: headlineColor),
            ),
          ),
          const SizedBox(height: 6),
          if (updatedAt case final time?)
            // Only the clock time takes the figure face; the word stays in
            // the text face, as a reading's unit does.
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: 'Updated ', style: text.bodySmall),
                  TextSpan(
                    text: time,
                    style: Care.figure(p, size: 13.5, weight: FontWeight.w500, color: p.inkFaint),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            )
          else
            Text(
              'Readings appear here as soon as the wristband sends them.',
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
          if (fall) ...[
            const SizedBox(height: 20),
            EmergencyActions(
              palette: p,
              calling: contacting,
              clearing: resetting,
              onCall: onCallPatient,
              onMarkSafe: onMarkSafe,
            ),
          ],
        ],
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  final AppPalette palette;
  final String title;
  final String value;
  final String unit;
  final LampState state;
  final String status;
  final String range;
  final Widget scale;

  const _Readout({
    required this.palette,
    required this.title,
    required this.value,
    required this.unit,
    required this.state,
    required this.status,
    required this.range,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Plate(
      palette: p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Lamp(palette: p, state: state, size: 10),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: text.titleSmall)),
            ],
          ),
          const SizedBox(height: 10),
          // Scales down rather than clipping if a large font setting meets
          // a three-digit reading.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                // The placeholder is for the eye; "No reading yet" below
                // already says it to a screen reader.
                ExcludeSemantics(
                  excluding: value == '--',
                  child: FigureSwitcher(text: value, style: Care.figure(p, size: 44)),
                ),
                // A unit beside a dash would read as a reading of nothing.
                if (value != '--') ...[
                  const SizedBox(width: 4),
                  Text(unit, style: text.titleSmall!.copyWith(color: p.inkFaint)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          scale,
          const SizedBox(height: 10),
          Text(status, style: text.labelMedium!.copyWith(color: p.lampInk(state))),
          const SizedBox(height: 2),
          Text(range, style: text.bodySmall),
        ],
      ),
    );
  }
}

class _MotionPlate extends StatelessWidget {
  final AppPalette palette;
  final CurrentVitals vitals;
  final bool hasReading;

  const _MotionPlate({required this.palette, required this.vitals, required this.hasReading});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    // deviceStatus is the authoritative fall signal; motionStatus is a
    // separate hardware field that can lag behind it, so a fall always
    // wins here.
    final fall = vitals.isDanger;
    final state = fall ? LampState.danger : (hasReading ? LampState.safe : LampState.off);
    final value = fall ? 'Fall detected' : (hasReading ? vitals.motionStatus : '--');
    final caption = fall ? 'Fall alert active' : (hasReading ? 'No fall detected' : 'No reading yet');

    return Plate(
      palette: p,
      child: Row(
        children: [
          Lamp(palette: p, state: state, size: 10, breathe: fall),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Motion', style: text.titleSmall),
                const SizedBox(height: 2),
                Text(caption, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ExcludeSemantics(
              excluding: value == '--',
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: text.titleMedium!.copyWith(color: fall ? p.dangerInk : p.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

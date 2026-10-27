import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../care_format.dart';
import '../theme/mediwrist_theme.dart';
import '../vitals_service.dart';

/// Which readings get a time label on the x-axis, for readings 0 to
/// [lastIndex] with room for at most [maxLabels]. Both ends are always
/// labelled, so the axis says where the chart starts as well as "now", and
/// the rest are spread evenly between them (to the nearest reading).
Set<int> trendAxisTicks(int lastIndex, int maxLabels) {
  if (lastIndex <= 0) return {0};
  final labels = maxLabels.clamp(2, lastIndex + 1);
  return {for (var k = 0; k < labels; k++) (lastIndex * k / (labels - 1)).round()};
}

/// How far back Trends looks.
enum TrendWindow {
  latest('Latest', null),
  day('24 Hours', Duration(hours: 24)),
  week('7 Days', Duration(days: 7));

  final String label;

  /// Null for the latest readings, however old.
  final Duration? span;

  const TrendWindow(this.label, this.span);
}

/// At most [max] readings to draw, from however many there are, so a week
/// of readings stays a line a caregiver can read. Each stretch of the
/// timeline keeps its latest reading, unless something in it was outside
/// the safe range: then it keeps the one furthest outside, so thinning
/// never hides an alarm.
List<VitalsHistoryPoint> trendSample(
  List<VitalsHistoryPoint> points,
  int max, {
  required int Function(VitalsHistoryPoint) valueOf,
  required double safeMin,
  required double safeMax,
}) {
  if (points.length <= max) return points;
  double outside(VitalsHistoryPoint p) {
    final v = valueOf(p).toDouble();
    return v < safeMin ? safeMin - v : (v > safeMax ? v - safeMax : 0);
  }

  final per = points.length / max;
  return [
    for (var b = 0; b < max; b++)
      () {
        final bucket = points.sublist((b * per).floor(), math.min(points.length, ((b + 1) * per).floor()));
        final worst = bucket.reduce((a, c) => outside(c) > outside(a) ? c : a);
        return outside(worst) > 0 ? worst : bucket.last;
      }(),
  ];
}

/// Trends: one reading at a time over the last readings the wristband
/// sent, drawn against its safe range in one window. The line is ink (it's
/// data, not status) and only readings outside the range are lit, in amber.
class TrendsView extends StatelessWidget {
  final AppPalette palette;
  final List<VitalsHistoryPoint> points;
  final bool loading;
  final VitalThresholds thresholds;

  /// 0 = heart rate, 1 = blood oxygen.
  final int metric;
  final ValueChanged<int> onMetricChanged;

  /// How far back [points] reach. Without [onWindowChanged] there is no
  /// choice to offer and the window keys are hidden.
  final TrendWindow window;
  final ValueChanged<TrendWindow>? onWindowChanged;

  const TrendsView({
    super.key,
    required this.palette,
    required this.points,
    required this.loading,
    required this.thresholds,
    required this.metric,
    required this.onMetricChanged,
    this.window = TrendWindow.latest,
    this.onWindowChanged,
  });

  /// Most readings drawn at once; more than this on a phone is a smear.
  static const int _maxDrawn = 60;

  bool get _heart => metric == 0;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SingleChildScrollView(
      padding: Mw.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // "Blood oxygen" needs about 150dp with its icon and 120dp
          // without; the icons go first, then the two keys stack.
          MwSegmented<int>(
            palette: p,
            segments: const [
              MwSegment(value: 0, label: 'Heart Rate', icon: Icons.favorite_border_rounded),
              MwSegment(value: 1, label: 'Blood Oxygen', icon: Icons.water_drop_outlined),
            ],
            selected: metric,
            onChanged: onMetricChanged,
            iconsFrom: 330,
            rowFrom: 260,
            semanticSuffix: 'trend',
          ),
          const SizedBox(height: Mw.stackGap),
          // With nothing to chart, the window's tabs stand above the notice,
          // so another span can still be chosen.
          if (points.isEmpty && onWindowChanged != null) ...[
            _WindowTabs(palette: p, selected: window, onChanged: onWindowChanged!),
            const SizedBox(height: Mw.space2),
          ],
          if (loading && points.isEmpty)
            MwLoadingNotice(palette: p, label: 'Loading readings', shape: LoadingShape.chart)
          else if (points.isEmpty)
            MwEmptyNotice(
              palette: p,
              icon: Icons.show_chart_rounded,
              title: window == TrendWindow.latest ? 'No Readings Yet' : 'No Readings in the Last ${window.label}',
              message: window == TrendWindow.latest
                  ? 'Trends appear once the wristband starts sending readings.'
                  : 'Choose Latest to see the most recent readings, however old.',
            )
          else
            _chartWindow(context),
        ],
      ),
    );
  }

  double get _safeMin => (_heart ? thresholds.minHeartRate : thresholds.minSpo2).toDouble();
  double get _safeMax => _heart ? thresholds.maxHeartRate.toDouble() : 100;
  String get _unit => _heart ? 'bpm' : '%';

  int _valueOf(VitalsHistoryPoint point) => _heart ? point.heartRate : point.spo2;
  bool _outOfRange(double v) => v < _safeMin || v > _safeMax;

  /// The safe range's two limits: engraved dashes, not the status green, so
  /// they frame the reading without competing with it.
  Color _limitColor(AppPalette p) => p.edge.withValues(alpha: 0.7);

  Widget _chartWindow(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final values = points.map(_valueOf).toList();
    final latest = values.last;
    final drawn = trendSample(points, _maxDrawn, valueOf: _valueOf, safeMin: _safeMin, safeMax: _safeMax);
    final count = points.length == 1 ? 'the latest reading' : '${points.length} readings';
    final reach = switch (window) {
      TrendWindow.latest => points.length == 1 ? 'The latest reading' : 'The last ${points.length} readings',
      _ => 'The last ${window.label.toLowerCase()}, $count',
    };
    final lowest = values.reduce(math.min);
    final highest = values.reduce(math.max);

    return MwWindow(
      palette: p,
      padding: const EdgeInsets.fromLTRB(Mw.gutter, Mw.space4, Mw.space3, Mw.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: Mw.space1),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      _heart ? Icons.favorite_border_rounded : Icons.water_drop_outlined,
                      size: Mw.legendIcon + 2,
                      color: p.inkSoft,
                    ),
                  ),
                ),
                const SizedBox(width: Mw.space2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_heart ? 'Heart Rate' : 'Blood Oxygen', style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text(reach, style: text.bodySmall),
                      // The chart is spaced by reading, not by clock, so a gap in
                      // the band's reporting needs saying in words.
                      if (points.last.timestamp > 0)
                        Text('Last reading ${careEventTime(points.last.timestamp)}', style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (onWindowChanged case final choose?) ...[
            const SizedBox(height: Mw.space2),
            // Shifted by the tabs' own padding, so the first label starts on
            // the window's text edge, under the glyph above.
            Transform.translate(
              offset: const Offset(-Mw.space2, 0),
              child: _WindowTabs(palette: p, selected: window, onChanged: choose),
            ),
          ],
          const SizedBox(height: Mw.space4),
          // Three figures on one column grid, so they're compared at a glance.
          Wrap(
            spacing: Mw.space6,
            runSpacing: Mw.space3,
            children: [
              _Stat(palette: p, label: 'Latest', value: '$latest', unit: _unit, out: _outOfRange(latest.toDouble())),
              _Stat(palette: p, label: 'Lowest', value: '$lowest', unit: _unit, out: _outOfRange(lowest.toDouble())),
              _Stat(palette: p, label: 'Highest', value: '$highest', unit: _unit, out: _outOfRange(highest.toDouble())),
            ],
          ),
          const SizedBox(height: Mw.space4),
          MwEngravedRule(palette: p, height: 4),
          const SizedBox(height: Mw.space4),
          Semantics(
            label:
                '${_heart ? 'Heart rate' : 'Blood oxygen'} chart of '
                '${reach.toLowerCase()}. '
                'Latest $latest, lowest $lowest, highest $highest ${_heart ? 'beats per minute' : 'percent'}.',
            child: ExcludeSemantics(
              child: SizedBox(
                // The chart is the whole point of this tab, so on a tall
                // phone it takes the height instead of leaving it empty.
                height: (MediaQuery.sizeOf(context).height * 0.34).clamp(200.0, 320.0),
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      LineChart(_chartData(p, constraints.maxWidth, MediaQuery.textScalerOf(context), drawn)),
                ),
              ),
            ),
          ),
          const SizedBox(height: Mw.space3),
          Row(
            children: [
              // The band in miniature: its groove between its two limits.
              Container(
                width: 20,
                height: 12,
                decoration: BoxDecoration(
                  color: p.groove,
                  border: Border.symmetric(horizontal: BorderSide(color: _limitColor(p))),
                ),
              ),
              const SizedBox(width: Mw.space2),
              Expanded(
                child: Text(
                  _heart
                      ? 'Safe range ${thresholds.minHeartRate}–${thresholds.maxHeartRate} bpm'
                      : 'Safe range ${thresholds.minSpo2}% and above',
                  style: text.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Bare HH:mm for the axis: the full time with AM/PM is too wide to
  /// repeat across a phone-width chart. Over more than a day and a half,
  /// the hour stops meaning much and the axis names days ("23 Sep").
  String _axisTime(int ms, {bool days = false}) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    if (days) return '${d.day} ${_months[d.month - 1]}';
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  LineChartData _chartData(AppPalette p, double width, TextScaler scaler, List<VitalsHistoryPoint> points) {
    final spots = [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), _valueOf(points[i]).toDouble())];
    final values = spots.map((s) => s.y);
    final dataMin = values.reduce(math.min);
    final dataMax = values.reduce(math.max);

    // A y-range that always shows the whole safe band plus the data, on
    // round steps so every axis label is a value a caregiver would say.
    final step = _heart ? 20.0 : 2.0;
    var minY = (math.min(dataMin, _safeMin) - step / 2);
    var maxY = (math.max(dataMax, _safeMax) + step / 2);
    minY = (minY / step).floorToDouble() * step;
    maxY = (maxY / step).ceilToDouble() * step;
    if (!_heart) maxY = math.min(maxY, 100);
    final interval = ((maxY - minY) / step) > 6 ? step * 2 : step;

    // Axis text follows the system font size, so the space reserved for it
    // (and how many time labels fit) is worked out from the scaled size.
    // Rubik's tabular digits are about 0.62em wide.
    const axisFont = 12.0;
    final digit = scaler.scale(axisFont) * 0.64;
    final leftReserved = math.max(36.0, digit * 3 + 10);
    final days = points.last.timestamp - points.first.timestamp > const Duration(hours: 36).inMilliseconds;
    final timeLabelWidth = digit * (days ? 6 : 5) + 8;
    // The end labels are nudged inward to stay inside the chart, so each
    // label needs its own width plus half a neighbour's, and a clear gap.
    final lastIndex = points.length - 1;
    final fit = ((width - leftReserved) / (timeLabelWidth * 1.5 + 24)).floor() + 1;
    final labelIndexes = trendAxisTicks(lastIndex, fit.clamp(2, 5));
    final axisStyle = MwType.figure(p, size: axisFont, weight: FontWeight.w400, color: p.inkFaint);

    FlDotCirclePainter bead(double y, {double radius = 4.5}) => FlDotCirclePainter(
      radius: radius,
      color: _outOfRange(y) ? p.warn : p.ink,
      strokeWidth: _outOfRange(y) ? 1.5 : 2.5,
      strokeColor: _outOfRange(y) ? p.warnInk : p.face,
    );

    return LineChartData(
      minY: minY,
      maxY: maxY,
      minX: 0,
      maxX: math.max(1, lastIndex).toDouble(),
      // The safe range is context, not the subject: the groove tone between
      // two engraved limits, so the line stays the thing read.
      rangeAnnotations: RangeAnnotations(
        horizontalRangeAnnotations: [
          HorizontalRangeAnnotation(y1: _safeMin, y2: math.min(_safeMax, maxY), color: p.groove.withValues(alpha: 0.8)),
        ],
      ),
      extraLinesData: ExtraLinesData(
        extraLinesOnTop: false,
        horizontalLines: [
          HorizontalLine(y: _safeMin, color: _limitColor(p), strokeWidth: 1, dashArray: const [5, 4]),
          if (_safeMax < maxY)
            HorizontalLine(y: _safeMax, color: _limitColor(p), strokeWidth: 1, dashArray: const [5, 4]),
        ],
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (_) => FlLine(color: p.hairline, strokeWidth: 1),
      ),
      // The top and bottom of the scale are ruled like the lines between, so
      // the end labels each sit on a line of their own.
      borderData: FlBorderData(
        show: true,
        border: Border.symmetric(horizontal: BorderSide(color: p.hairline)),
      ),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: leftReserved,
            interval: interval,
            getTitlesWidget: (value, meta) {
              if (value == meta.max && value != maxY) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                child: Text(value.toInt().toString(), style: axisStyle),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: scaler.scale(axisFont) + 15,
            getTitlesWidget: (value, meta) {
              final i = value.toInt();
              if (i != value || !labelIndexes.contains(i)) return const SizedBox.shrink();
              return SideTitleWidget(
                meta: meta,
                fitInside: SideTitleFitInsideData.fromTitleMeta(meta),
                child: Text(_axisTime(points[i].timestamp, days: days), style: axisStyle),
              );
            },
          ),
        ),
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => p.ink,
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          tooltipBorderRadius: Mw.radius(Mw.chipRadius),
          tooltipPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          getTooltipItems: (spots) => spots
              .map(
                (s) => LineTooltipItem(
                  '${s.y.toInt()}${_heart ? ' bpm' : '%'}\n',
                  MwType.figure(p, size: 16, color: p.face),
                  children: [
                    TextSpan(
                      text: days
                          ? '${_axisTime(points[s.x.toInt()].timestamp, days: true)}, ${_axisTime(points[s.x.toInt()].timestamp)}'
                          : _axisTime(points[s.x.toInt()].timestamp),
                      style: MwType.figure(p, size: 12, weight: FontWeight.w400, color: p.face.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              )
              .toList(),
        ),
        getTouchedSpotIndicator: (bar, indexes) => indexes
            .map(
              (_) => TouchedSpotIndicatorData(
                FlLine(color: p.edge, strokeWidth: 1, dashArray: const [3, 3]),
                FlDotData(getDotPainter: (spot, _, _, _) => bead(spot.y, radius: 6)),
              ),
            )
            .toList(),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          curveSmoothness: 0.2,
          preventCurveOverShooting: true,
          color: p.ink,
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            // Only the readings that matter get a bead: every one outside
            // the safe range, and the latest, so "now" is found first.
            checkToShowDot: (spot, bar) => _outOfRange(spot.y) || spot.x == lastIndex,
            getDotPainter: (spot, _, _, _) => bead(spot.y),
          ),
          belowBarData: BarAreaData(show: false),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final AppPalette palette;
  final String label;
  final String value;
  final String unit;
  final bool out;

  const _Stat({required this.palette, required this.label, required this.value, required this.unit, required this.out});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: text.bodySmall),
        const SizedBox(height: Mw.space1),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            // Out of range is said by the icon's shape and the amber ink
            // together, never by the colour alone.
            if (out) ...[
              Icon(Icons.warning_amber_rounded, size: 16, color: p.warnInk, semanticLabel: 'Outside the safe range'),
              const SizedBox(width: Mw.space1),
            ],
            Text(value, style: MwType.figure(p, size: 26, color: out ? p.warnInk : p.ink)),
            SizedBox(width: unit == '%' ? 2 : 4),
            Text(unit, style: MwType.unit(p)),
          ],
        ),
      ],
    );
  }
}

/// How far back the chart looks, as three text tabs rather than a second
/// row of keys: the metric is the choice that matters, the span a detail of
/// the chart. The current one is in ink with the latch lamp under it; the
/// others are faint ink. Each is a full 48dp target.
class _WindowTabs extends StatelessWidget {
  final AppPalette palette;
  final TrendWindow selected;
  final ValueChanged<TrendWindow> onChanged;

  const _WindowTabs({required this.palette, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: Mw.space1,
      children: [
        for (final w in TrendWindow.values)
          Semantics(
            button: true,
            selected: w == selected,
            inMutuallyExclusiveGroup: true,
            label: '${w.label} of readings',
            excludeSemantics: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(Mw.wellRadius),
              onTap: () {
                if (w != selected) HapticFeedback.selectionClick();
                onChanged(w);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Mw.target),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Mw.space2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: Mw.space2),
                      // The spans not chosen step back to faint ink, so the
                      // current one reads by its weight of ink as well as its lamp.
                      Text(w.label, style: text.labelLarge!.copyWith(color: w == selected ? p.ink : p.inkFaint)),
                      const SizedBox(height: Mw.space1),
                      Opacity(opacity: w == selected ? 1 : 0, child: MwLatchLamp(color: p.accent)),
                      const SizedBox(height: Mw.space1),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

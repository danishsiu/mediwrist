import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../care_theme.dart';
import '../care_widgets.dart';
import '../theme_palette.dart';
import '../vitals_service.dart';

/// Trends: one reading at a time over the last readings the wristband
/// sent, drawn against its safe range. The line is ink — it's data, not
/// status — and only readings outside the range are lit, in amber.
class TrendsView extends StatelessWidget {
  final AppPalette palette;
  final List<VitalsHistoryPoint> points;
  final bool loading;
  final VitalThresholds thresholds;

  /// 0 = heart rate, 1 = blood oxygen.
  final int metric;
  final ValueChanged<int> onMetricChanged;

  const TrendsView({
    super.key,
    required this.palette,
    required this.points,
    required this.loading,
    required this.thresholds,
    required this.metric,
    required this.onMetricChanged,
  });

  bool get _heart => metric == 0;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SingleChildScrollView(
      padding: Care.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // "Blood oxygen" needs about 150dp with its icon and 120dp
              // without. The icons go first; past that the two choices stack
              // rather than break a label across lines.
              final room = constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
              final withIcons = room >= 300;
              ButtonSegment<int> segment(int value, IconData icon, String label) => ButtonSegment(
                value: value,
                icon: withIcons ? Icon(icon) : null,
                label: Text(label),
              );
              return SegmentedButton<int>(
                showSelectedIcon: false,
                direction: room >= 244 ? Axis.horizontal : Axis.vertical,
                segments: [
                  segment(0, Icons.favorite_border_rounded, 'Heart rate'),
                  segment(1, Icons.water_drop_outlined, 'Blood oxygen'),
                ],
                selected: {metric},
                onSelectionChanged: (s) => onMetricChanged(s.first),
              );
            },
          ),
          const SizedBox(height: Care.stackGap),
          if (loading && points.isEmpty)
            LoadingNotice(palette: p, label: 'Loading readings', shape: LoadingShape.chart)
          else if (points.isEmpty)
            EmptyNotice(
              palette: p,
              title: 'No readings yet',
              message: 'Trends appear once the wristband starts sending readings.',
            )
          else
            _chartPlate(context),
        ],
      ),
    );
  }

  double get _safeMin => (_heart ? thresholds.minHeartRate : thresholds.minSpo2).toDouble();
  double get _safeMax => _heart ? thresholds.maxHeartRate.toDouble() : 100;
  String get _unit => _heart ? 'bpm' : '%';

  int _valueOf(VitalsHistoryPoint point) => _heart ? point.heartRate : point.spo2;
  bool _outOfRange(double v) => v < _safeMin || v > _safeMax;

  Widget _chartPlate(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final values = points.map(_valueOf).toList();
    final latest = values.last;
    final lowest = values.reduce(math.min);
    final highest = values.reduce(math.max);

    return Plate(
      palette: p,
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Text(_heart ? 'Heart rate' : 'Blood oxygen', style: text.titleMedium),
          ),
          const SizedBox(height: 2),
          Text(points.length == 1 ? 'The latest reading' : 'The last ${points.length} readings', style: text.bodySmall),
          const SizedBox(height: 14),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _Stat(palette: p, label: 'Latest', value: '$latest', unit: _unit, out: _outOfRange(latest.toDouble())),
              _Stat(palette: p, label: 'Lowest', value: '$lowest', unit: _unit, out: _outOfRange(lowest.toDouble())),
              _Stat(palette: p, label: 'Highest', value: '$highest', unit: _unit, out: _outOfRange(highest.toDouble())),
            ],
          ),
          const SizedBox(height: 18),
          Semantics(
            label:
                '${_heart ? 'Heart rate' : 'Blood oxygen'} chart of '
                '${points.length == 1 ? 'the latest reading' : 'the last ${points.length} readings'}. '
                'Latest $latest, lowest $lowest, highest $highest ${_heart ? 'beats per minute' : 'percent'}.',
            child: ExcludeSemantics(
              child: SizedBox(
                // The chart is the whole point of this tab, so on a tall
                // phone it takes the height instead of leaving it as wall.
                height: (MediaQuery.sizeOf(context).height * 0.34).clamp(200.0, 320.0),
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      LineChart(_chartData(p, constraints.maxWidth, MediaQuery.textScalerOf(context))),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 18,
                height: 10,
                decoration: BoxDecoration(
                  color: p.safeWash,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: p.safe.withValues(alpha: 0.6)),
                ),
              ),
              const SizedBox(width: 8),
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

  /// Bare HH:mm for the axis — the live-vitals timestamp (seconds plus
  /// AM/PM) is too wide to repeat across a phone-width chart.
  String _axisTime(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  LineChartData _chartData(AppPalette p, double width, TextScaler scaler) {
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

    // Axis text follows the system font size, so the space reserved for
    // it — and how many time labels fit — is worked out from the scaled
    // size rather than fixed. Mono digits are ~0.62em wide.
    const axisFont = 11.0;
    final digit = scaler.scale(axisFont) * 0.62;
    final leftReserved = math.max(36.0, digit * 3 + 10);
    // Five digits plus the label's own padding, which the estimate above
    // leaves out.
    final timeLabelWidth = digit * 5 + 8;
    // The end labels get nudged inward to stay inside the chart, so each
    // label needs its own width plus half a neighbour's, and a clear gap,
    // or the first two and last two times run together.
    final lastIndex = points.length - 1;
    final fit = ((width - leftReserved) / (timeLabelWidth * 1.5 + 24)).floor() + 1;
    final count = math.min(fit.clamp(2, 5), points.length);
    final labelIndexes = {for (var j = 0; j < count; j++) count == 1 ? 0 : (j * lastIndex / (count - 1)).round()};
    final axisStyle = Care.figure(p, size: axisFont, weight: FontWeight.w500, color: p.inkFaint);

    return LineChartData(
      minY: minY,
      maxY: maxY,
      minX: 0,
      maxX: math.max(1, lastIndex).toDouble(),
      rangeAnnotations: RangeAnnotations(
        horizontalRangeAnnotations: [
          HorizontalRangeAnnotation(y1: _safeMin, y2: math.min(_safeMax, maxY), color: p.safeWash),
        ],
      ),
      extraLinesData: ExtraLinesData(
        extraLinesOnTop: false,
        horizontalLines: [
          HorizontalLine(y: _safeMin, color: p.safe.withValues(alpha: 0.7), strokeWidth: 1, dashArray: const [4, 4]),
          if (_safeMax < maxY)
            HorizontalLine(y: _safeMax, color: p.safe.withValues(alpha: 0.7), strokeWidth: 1, dashArray: const [4, 4]),
        ],
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: interval,
        getDrawingHorizontalLine: (_) => FlLine(color: p.hairline, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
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
                child: Text(_axisTime(points[i].timestamp), style: axisStyle),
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
          tooltipBorderRadius: const BorderRadius.all(Radius.circular(8)),
          getTooltipItems: (spots) => spots
              .map(
                (s) => LineTooltipItem(
                  '${s.y.toInt()}${_heart ? ' bpm' : '%'}\n',
                  Care.figure(p, size: 15, weight: FontWeight.w600, color: p.plate),
                  children: [
                    TextSpan(
                      text: _axisTime(points[s.x.toInt()].timestamp),
                      style: Care.figure(p, size: 12, weight: FontWeight.w500, color: p.plate.withValues(alpha: 0.8)),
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
                FlDotData(
                  getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
                    radius: 5,
                    color: _outOfRange(spot.y) ? p.warn : p.ink,
                    strokeWidth: 2,
                    strokeColor: p.plate,
                  ),
                ),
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
            // Only the readings that matter get a dot: every one outside
            // the safe range, and the latest.
            checkToShowDot: (spot, bar) => _outOfRange(spot.y) || spot.x == lastIndex,
            getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
              radius: 4.5,
              color: _outOfRange(spot.y) ? p.warn : p.ink,
              strokeWidth: _outOfRange(spot.y) ? 1.5 : 2,
              strokeColor: _outOfRange(spot.y) ? p.warnInk : p.plate,
            ),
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
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            if (out) ...[Lamp(palette: p, state: LampState.warn, size: 8), const SizedBox(width: 6)],
            Text(value, style: Care.figure(p, size: 22, color: out ? p.warnInk : p.ink)),
            const SizedBox(width: 3),
            Text(unit, style: text.bodySmall),
          ],
        ),
      ],
    );
  }
}

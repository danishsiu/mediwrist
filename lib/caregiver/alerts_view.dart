import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../care_format.dart';
import '../theme/mediwrist_theme.dart';
import '../vitals_service.dart';

/// Alerts, read like the log on a nurse-call panel. A live fall owns the
/// top of the screen with its two responses, the same Call key as Vitals.
/// Below it, every alert that still needs the caregiver gets a window of its
/// own, tinted by its severity, with its reading placed on its safe range
/// and one strong Acknowledge key that latches down when pressed. What's
/// already been handled is engraved into the body as a quiet timeline.
class AlertsView extends StatelessWidget {
  final AppPalette palette;
  final List<AlertEntry> alerts;
  final bool loading;
  final bool isDanger;
  final bool contacting;
  final bool resetting;
  final VoidCallback onCallPatient;
  final VoidCallback onMarkSafe;
  final ValueChanged<String> onAcknowledge;

  /// Acknowledges every open alert at once; offered only while two or more
  /// are open, and hidden when null.
  final ValueChanged<List<String>>? onAcknowledgeAll;
  final bool acknowledgingAll;

  /// Clears the acknowledged history; null hides the option.
  final VoidCallback? onClearAcknowledged;
  final bool clearing;

  const AlertsView({
    super.key,
    required this.palette,
    required this.alerts,
    required this.loading,
    required this.isDanger,
    required this.contacting,
    required this.resetting,
    required this.onCallPatient,
    required this.onMarkSafe,
    required this.onAcknowledge,
    this.onAcknowledgeAll,
    this.acknowledgingAll = false,
    this.onClearAcknowledged,
    this.clearing = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final open = [
      for (final a in alerts)
        if (!a.resolved) a,
    ];
    final done = [
      for (final a in alerts)
        if (a.resolved) a,
    ];

    // Each open alert in its own window; an acknowledged one leaves and the
    // ones below close up behind it.
    Widget openList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < open.length; i++) ...[
          if (i > 0) const SizedBox(height: Mw.stackGap),
          _OpenAlertWindow(
            key: ValueKey(open[i].id),
            palette: p,
            alert: open[i],
            onAcknowledge: () => onAcknowledge(open[i].id),
          ),
        ],
      ],
    );
    // With animations removed, close up instantly: an AnimatedSize given a
    // zero duration relayouts itself mid-layout and throws.
    if (!Mw.reduceMotion(context)) {
      openList = AnimatedSize(duration: Mw.reveal, curve: Mw.settle, alignment: Alignment.topCenter, child: openList);
    }

    return SingleChildScrollView(
      padding: Mw.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDanger)
            MwStatusPanel(
              palette: p,
              state: RingState.fall,
              headline: 'Fall Detected',
              detail: 'The wristband detected a possible fall',
              lead: MwCallKey(palette: p, busy: contacting, onPressed: onCallPatient),
              child: MwEmergencyKeys(
                palette: p,
                showCall: false,
                calling: contacting,
                clearing: resetting,
                onCall: onCallPatient,
                onMarkSafe: onMarkSafe,
              ),
            ),
          if (alerts.isEmpty && !isDanger)
            loading
                ? MwLoadingNotice(palette: p, label: 'Loading alerts')
                : MwEmptyNotice(
                    palette: p,
                    icon: Icons.notifications_none_rounded,
                    title: 'No Alerts',
                    message: 'Falls and out-of-range readings will be listed here.',
                  ),
          if (open.isEmpty && done.isNotEmpty && !isDanger) _NothingOpen(palette: p),
          if (open.isNotEmpty) ...[
            if (isDanger) const SizedBox(height: Mw.sectionGap),
            MwLegend(
              'Needs Attention',
              palette: p,
              // Wraps rather than squeezing, at the largest text sizes.
              trailing: Wrap(
                spacing: Mw.space2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (open.length > 1 && onAcknowledgeAll != null)
                    _AcknowledgeAllButton(
                      palette: p,
                      busy: acknowledgingAll,
                      onPressed: () => onAcknowledgeAll!([for (final a in open) a.id]),
                    ),
                  _CountPill(palette: p, count: open.length),
                ],
              ),
            ),
            openList,
          ],
          if (done.isNotEmpty) ...[
            // Something always sits above the history: the fall, the open
            // alerts, or the "nothing needs your attention" line.
            const SizedBox(height: Mw.sectionGap),
            MwLegend(
              'Acknowledged',
              palette: p,
              trailing: onClearAcknowledged == null
                  ? null
                  : _ClearButton(palette: p, clearing: clearing, onPressed: onClearAcknowledged!),
            ),
            const SizedBox(height: Mw.space1),
            _Timeline(palette: p, alerts: done),
          ],
        ],
      ),
    );
  }
}

/// A short, scannable reading of an alert: what happened and the number
/// that matters, instead of the full sentence stored with it. Recognises
/// the heart-rate and oxygen alerts the app itself writes (see
/// HomeScreen._checkThresholdBreach) and fall alerts; anything else falls
/// back to the stored title and message unchanged.
class AlertSummary {
  /// "Heart Rate High", "Blood Oxygen Low", "Fall Detected": Title Case, as
  /// every header is, and the same words Vitals uses for the same reading.
  final String headline;

  /// The measurement itself, set as a figure: "199 bpm", "67%".
  final String? reading;

  /// What the reading is judged against, or the stored message when the
  /// alert isn't one the app recognises.
  final String? context;

  /// The same reading as numbers, when the alert carries them, so it can be
  /// placed on its range: the value, its unit, and the safe range (an
  /// oxygen alert's range runs up to 100%).
  final int? value;
  final String? unit;
  final int? safeLow;
  final int? safeHigh;

  const AlertSummary({
    required this.headline,
    this.reading,
    this.context,
    this.value,
    this.unit,
    this.safeLow,
    this.safeHigh,
  });

  factory AlertSummary.of(AlertEntry alert) {
    final title = alert.title.toLowerCase();
    final message = alert.message.trim();

    if (title.contains('heart')) {
      final value = RegExp(r'(\d+)\s*bpm', caseSensitive: false).firstMatch(message);
      if (value != null) {
        final v = int.parse(value.group(1)!);
        final range = RegExp(r'\((\d+)\s*-\s*(\d+)\s*bpm\)', caseSensitive: false).firstMatch(message);
        if (range == null) {
          return AlertSummary(headline: 'Heart Rate Out of Range', reading: '$v bpm', value: v, unit: 'bpm');
        }
        final lo = int.parse(range.group(1)!);
        final hi = int.parse(range.group(2)!);
        final direction = v > hi ? 'High' : (v < lo ? 'Low' : 'Out of Range');
        return AlertSummary(
          headline: 'Heart Rate $direction',
          reading: '$v bpm',
          context: 'safe range $lo–$hi',
          value: v,
          unit: 'bpm',
          safeLow: lo,
          safeHigh: hi,
        );
      }
    }

    if (title.contains('oxygen') || message.toLowerCase().contains('spo2')) {
      final value = RegExp(r'(\d+)\s*%').firstMatch(message);
      if (value != null) {
        final v = int.parse(value.group(1)!);
        final minimum = RegExp(r'minimum\s*\((\d+)\s*%\)', caseSensitive: false).firstMatch(message);
        final lo = minimum == null ? null : int.parse(minimum.group(1)!);
        return AlertSummary(
          headline: 'Blood Oxygen Low',
          reading: '$v%',
          context: lo == null ? null : 'safe $lo% and above',
          value: v,
          unit: '%',
          safeLow: lo,
          safeHigh: lo == null ? null : 100,
        );
      }
    }

    if (title.contains('fall')) {
      return AlertSummary(headline: 'Fall Detected', context: message.isEmpty ? null : message);
    }

    return AlertSummary(headline: alert.title, context: message.isEmpty ? null : message);
  }
}

/// Shown instead of an empty "Needs Attention" group once everything has
/// been handled, so the first thing on the screen still answers the
/// question the caregiver came with.
class _NothingOpen extends StatelessWidget {
  final AppPalette palette;
  const _NothingOpen({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return MwWindow(
      palette: p,
      padding: const EdgeInsets.fromLTRB(Mw.gutter, Mw.space3, Mw.gutter, Mw.space3),
      child: Row(
        children: [
          // A status, so it takes the status green; the accent never
          // reports one.
          MwGlyphWell(palette: p, icon: Icons.done_all_rounded, color: p.safeInk, fill: p.safeWash),
          const SizedBox(width: Mw.space3),
          Expanded(child: Text('No Open Alerts', style: Theme.of(context).textTheme.titleSmall)),
        ],
      ),
    );
  }
}

/// How many alerts still need the caregiver: a figure in a small amber
/// well, so the count itself says "waiting on you".
class _CountPill extends StatelessWidget {
  final AppPalette palette;
  final int count;

  const _CountPill({required this.palette, required this.count});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Semantics(
      label: count == 1 ? '1 alert' : '$count alerts',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: p.warnWash,
          shape: MwWellShape(radius: null, shade: p.shade, glint: p.glint),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Text('$count', style: MwType.figure(p, size: 16, color: p.warnInk)),
        ),
      ),
    );
  }
}

/// Acknowledges every open alert in one press: a text key in the accent,
/// since it acts on the list but, like Acknowledge, never reports a status.
class _AcknowledgeAllButton extends StatelessWidget {
  final AppPalette palette;
  final bool busy;
  final VoidCallback onPressed;

  const _AcknowledgeAllButton({required this.palette, required this.busy, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    // Words only: with a glyph it no longer fits beside the legend and
    // the count on an ordinary phone.
    return MwOnBody(
      palette: palette,
      child: TextButton(onPressed: busy ? null : onPressed, child: Text(busy ? 'Acknowledging…' : 'Acknowledge all')),
    );
  }
}

/// Housekeeping for the handled history, so it's a quiet legend in the
/// soft ink rather than the accent or red: red means a fall, and nothing
/// here is urgent.
class _ClearButton extends StatelessWidget {
  final AppPalette palette;
  final bool clearing;
  final VoidCallback onPressed;

  const _ClearButton({required this.palette, required this.clearing, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Clear acknowledged alerts',
      child: TextButton.icon(
        onPressed: clearing ? null : onPressed,
        style: TextButton.styleFrom(foregroundColor: palette.bodyInkSoft, iconColor: palette.bodyInkSoft),
        icon: clearing
            ? SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: palette.bodyInkFaint),
              )
            : const Icon(Icons.delete_sweep_outlined, size: 20),
        label: Text(clearing ? 'Clearing…' : 'Clear'),
      ),
    );
  }
}

/// What an alert's severity looks like: its glyph, its word, and the tint
/// and ink its window takes. Severity is said by the glyph's shape and the
/// word as well as the colour.
class _Severity {
  final IconData icon;
  final String word;
  final Color ink;
  final Color? tint;
  final Color? edge;
  final LedState state;

  const _Severity(this.icon, this.word, this.ink, this.tint, this.edge, this.state);

  factory _Severity.of(AppPalette p, String type) => switch (type) {
    'critical' => _Severity(
      Icons.error_outline_rounded,
      'Critical',
      p.dangerInk,
      p.dangerWash,
      p.danger.withValues(alpha: 0.5),
      LedState.danger,
    ),
    'warning' => _Severity(
      Icons.warning_amber_rounded,
      'Warning',
      p.warnInk,
      p.warnWash,
      p.warn.withValues(alpha: 0.6),
      LedState.warn,
    ),
    _ => _Severity(Icons.info_outline_rounded, 'Notice', p.inkSoft, null, null, LedState.off),
  };
}

/// An alert still waiting for the caregiver, in a window of its own tinted
/// by its severity: the severity and when it happened, the headline, the
/// reading as a figure placed on its safe range, and the Acknowledge key.
///
/// Pressing Acknowledge latches the key down at once and stamps a check,
/// so the press lands even on a slow connection; the alert then leaves as
/// the log updates. If it hasn't gone after a few seconds, the write didn't
/// land, and the key springs back so it can be pressed again.
class _OpenAlertWindow extends StatefulWidget {
  final AppPalette palette;
  final AlertEntry alert;
  final VoidCallback onAcknowledge;

  const _OpenAlertWindow({super.key, required this.palette, required this.alert, required this.onAcknowledge});

  @override
  State<_OpenAlertWindow> createState() => _OpenAlertWindowState();
}

class _OpenAlertWindowState extends State<_OpenAlertWindow> {
  bool _latched = false;
  Timer? _release;

  static const _springBack = Duration(seconds: 6);

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  void _acknowledge() {
    if (_latched) return;
    HapticFeedback.lightImpact();
    setState(() => _latched = true);
    widget.onAcknowledge();
    _release = Timer(_springBack, () {
      if (mounted) setState(() => _latched = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final text = Theme.of(context).textTheme;
    final summary = AlertSummary.of(widget.alert);
    final severity = _Severity.of(p, widget.alert.type);
    final value = summary.value;
    final low = summary.safeLow;
    final high = summary.safeHigh;
    final placed = value != null && low != null && high != null;
    final scale = MediaQuery.textScalerOf(context).scale(1);

    final headline = Text(summary.headline, style: text.headlineSmall);
    // The reading itself, the number the alert is about, set beside its
    // headline so the two read as one line: "Heart rate high  131 bpm".
    final Widget? figure = value == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$value', style: MwType.figure(p, size: 32, color: severity.ink)),
              SizedBox(width: summary.unit == '%' ? 2 : 5),
              Text(summary.unit ?? '', style: MwType.unit(p)),
            ],
          );
    final Widget? range = placed
        ? Text(
            // A word joiner after the dash, so a narrow line never breaks
            // the range in two ("50–" / "120").
            summary.unit == '%' ? 'Safe $low% and above' : 'Safe $low–⁠$high ${summary.unit}',
            style: text.bodySmall,
          )
        : null;

    return MwWindow(
      palette: p,
      tint: severity.tint,
      edge: severity.edge,
      padding: const EdgeInsets.fromLTRB(Mw.gutter, Mw.space3, Mw.gutter, Mw.space3),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Side by side while the headline keeps a readable column at the
          // current text size; stacked past that, never broken mid-word.
          final roomy = constraints.maxWidth / scale >= 270;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MergeSemantics(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Mw.space3,
                  runSpacing: Mw.space1,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(severity.icon, size: Mw.legendIcon, color: severity.ink),
                        const SizedBox(width: Mw.space2),
                        Text(severity.word, style: text.labelMedium!.copyWith(color: severity.ink)),
                      ],
                    ),
                    Text(careEventTime(widget.alert.timestamp), style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(height: Mw.space2),
              if (figure == null)
                headline
              else if (roomy)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(child: headline),
                    const SizedBox(width: Mw.space3),
                    figure,
                  ],
                )
              else ...[
                headline,
                const SizedBox(height: Mw.space1),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: figure),
              ],
              if (placed) ...[
                const SizedBox(height: Mw.space3),
                MwRangeGroove(
                  palette: p,
                  value: value.toDouble(),
                  min: summary.unit == '%'
                      ? math.min(low - 10.0, value - 2.0)
                      : math.min(low - (high - low) * 0.45, value - 5.0),
                  max: summary.unit == '%'
                      ? math.max(100.0, value.toDouble())
                      : math.max(high + (high - low) * 0.45, value + 5.0),
                  safeMin: low.toDouble(),
                  safeMax: high.toDouble(),
                  state: severity.state == LedState.off ? LedState.warn : severity.state,
                  semanticLabel: '${summary.headline}: ${summary.reading}, ${summary.context}.',
                ),
              ] else if (summary.context case final line?) ...[
                const SizedBox(height: Mw.space1),
                Text(line, maxLines: 3, overflow: TextOverflow.ellipsis, style: text.bodyMedium),
              ],
              const SizedBox(height: Mw.space3),
              // The range and the key share the last line, so an alert takes
              // about half the height it did.
              if (roomy)
                Row(
                  children: [
                    Expanded(child: range ?? const SizedBox.shrink()),
                    const SizedBox(width: Mw.space3),
                    _AcknowledgeKey(palette: p, latched: _latched, onPressed: _acknowledge),
                  ],
                )
              else ...[
                ?range,
                if (range != null) const SizedBox(height: Mw.space3),
                _AcknowledgeKey(palette: p, latched: _latched, onPressed: _acknowledge, expand: true),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// The Acknowledge key: a primary key sized to its legend, at the end of
/// the alert's last line. Once pressed it stays latched down in a green
/// well with a check stamped into it, the way a reset button on a panel
/// stays in. [expand] fills the width when the line has no room to share.
class _AcknowledgeKey extends StatelessWidget {
  final AppPalette palette;
  final bool latched;
  final VoidCallback onPressed;
  final bool expand;

  const _AcknowledgeKey({required this.palette, required this.latched, required this.onPressed, this.expand = false});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final Widget key = latched
        ? Semantics(
            key: const ValueKey('latched'),
            liveRegion: true,
            label: 'Acknowledged',
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minHeight: Mw.keyHeight),
              padding: const EdgeInsets.symmetric(horizontal: Mw.space4),
              alignment: expand ? Alignment.center : null,
              decoration: ShapeDecoration(
                color: p.safeWash,
                shape: MwWellShape(radius: null, shade: p.shade, glint: p.glint),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The check stamps in: it lands a size large and settles.
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1.6, end: 1),
                    duration: Mw.motion(context, Mw.stateChange),
                    curve: Mw.settle,
                    builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                    child: Icon(Icons.check_circle_rounded, size: 22, color: p.safe),
                  ),
                  const SizedBox(width: Mw.space2),
                  Text('Acknowledged', style: text.labelLarge!.copyWith(color: p.safeInk)),
                ],
              ),
            ),
          )
        : FilledButton.icon(
            key: const ValueKey('raised'),
            onPressed: onPressed,
            icon: const Icon(Icons.check_rounded),
            label: const Text('Acknowledge'),
          );
    final switcher = AnimatedSwitcher(
      duration: Mw.motion(context, const Duration(milliseconds: 160)),
      layoutBuilder: (current, previous) => Stack(
        fit: expand ? StackFit.passthrough : StackFit.loose,
        alignment: expand ? Alignment.center : Alignment.centerRight,
        children: [...previous, ?current],
      ),
      child: key,
    );
    return expand ? SizedBox(width: double.infinity, child: switcher) : switcher;
  }
}

/// The acknowledged history, engraved straight into the body: a cut rail
/// joining one small well per alert, each holding a check, newest first. It
/// is a record, not something to act on, so it sits in the body rather than
/// in a window.
class _Timeline extends StatelessWidget {
  final AppPalette palette;
  final List<AlertEntry> alerts;

  const _Timeline({required this.palette, required this.alerts});

  @override
  Widget build(BuildContext context) {
    return Padding(
      // The wells stand on the same column as the glyph wells above.
      padding: const EdgeInsets.only(left: Mw.space1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < alerts.length; i++)
            _TimelineEntry(palette: palette, alert: alerts[i], first: i == 0, last: i == alerts.length - 1),
        ],
      ),
    );
  }
}

class _TimelineEntry extends StatelessWidget {
  final AppPalette palette;
  final AlertEntry alert;
  final bool first;
  final bool last;

  const _TimelineEntry({required this.palette, required this.alert, required this.first, required this.last});

  static const double _node = 26;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final summary = AlertSummary.of(alert);
    // A non-breaking space keeps a reading and its unit on one line.
    final reading = summary.reading?.replaceAll(' ', ' ');
    final what = reading == null ? summary.headline : '${summary.headline} · $reading';
    Widget rail(bool shown) => shown ? _Rail(palette: p) : const SizedBox(width: 2);

    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 40,
              child: Column(
                children: [
                  // The first entry has no rail above it, so no gap either.
                  SizedBox(height: first ? 0 : 10, child: rail(!first)),
                  Container(
                    width: _node,
                    height: _node,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: p.window,
                      shape: MwWellShape(radius: null, shade: p.shade, glint: p.glint, depth: 1.5),
                    ),
                    child: Icon(Icons.check_rounded, size: 15, color: p.inkSoft, semanticLabel: 'Acknowledged'),
                  ),
                  Expanded(child: rail(!last)),
                ],
              ),
            ),
            const SizedBox(width: Mw.space3),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: first ? 2 : 12, bottom: last ? 0 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(what, style: text.titleMedium!.copyWith(color: p.bodyInkSoft)),
                    const SizedBox(height: 2),
                    Text(careEventTime(alert.timestamp), style: text.bodySmall!.copyWith(color: p.bodyInkFaint)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The rail between two wells: a groove cut into the body in the edge
/// tone, which holds in both modes (the shade alone vanished on charcoal).
class _Rail extends StatelessWidget {
  final AppPalette palette;
  const _Rail({required this.palette});

  @override
  Widget build(BuildContext context) => Container(width: 2, color: palette.bodyEdge);
}

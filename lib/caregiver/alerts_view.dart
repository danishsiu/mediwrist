import 'package:flutter/material.dart';
import '../care_theme.dart';
import '../care_widgets.dart';
import '../theme_palette.dart';
import '../vitals_service.dart';

/// Alerts, read like a nurse-call log. A live fall owns the top of the
/// screen with its two responses. Below it, what still needs the
/// caregiver comes first — each alert as a short headline and its reading,
/// with one clear Acknowledge — and what's already been handled drops into
/// a quiet, one-line history.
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

    return SingleChildScrollView(
      padding: Care.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDanger) ...[
            _LiveFall(
              palette: p,
              contacting: contacting,
              resetting: resetting,
              onCallPatient: onCallPatient,
              onMarkSafe: onMarkSafe,
            ),
            const SizedBox(height: Care.stackGap),
          ],
          if (alerts.isEmpty && !isDanger)
            loading
                ? LoadingNotice(palette: p, label: 'Loading alerts')
                : EmptyNotice(
                    palette: p,
                    title: 'No alerts',
                    message: 'Falls and out-of-range readings will be listed here.',
                  ),
          if (open.isEmpty && done.isNotEmpty && !isDanger) ...[
            _NothingOpen(palette: p),
            const SizedBox(height: Care.stackGap),
          ],
          if (open.isNotEmpty) ...[
            _AlertGroup(
              palette: p,
              title: 'Needs attention',
              count: open.length,
              children: [
                for (final a in open) _OpenAlertRow(palette: p, alert: a, onAcknowledge: () => onAcknowledge(a.id)),
              ],
            ),
            if (done.isNotEmpty) const SizedBox(height: Care.stackGap),
          ],
          if (done.isNotEmpty)
            _AlertGroup(
              palette: p,
              title: 'Acknowledged',
              trailing: onClearAcknowledged == null
                  ? null
                  : _ClearButton(palette: p, clearing: clearing, onPressed: onClearAcknowledged!),
              children: [for (final a in done) _DoneAlertRow(palette: p, alert: a)],
            ),
        ],
      ),
    );
  }
}

/// A short, scannable reading of an alert — what happened and the number
/// that matters — instead of the full sentence stored with it. Recognises
/// the heart-rate and oxygen alerts the app itself writes (see
/// HomeScreen._checkThresholdBreach) and fall alerts; anything else falls
/// back to the stored title and message unchanged.
class AlertSummary {
  /// "Heart rate high", "Blood oxygen low", "Fall detected".
  final String headline;

  /// The measurement itself, set as a figure: "199 bpm", "67%".
  final String? reading;

  /// What the reading is judged against, or the stored message when the
  /// alert isn't one the app recognises.
  final String? context;

  const AlertSummary({required this.headline, this.reading, this.context});

  factory AlertSummary.of(AlertEntry alert) {
    final title = alert.title.toLowerCase();
    final message = alert.message.trim();

    if (title.contains('heart')) {
      final value = RegExp(r'(\d+)\s*bpm', caseSensitive: false).firstMatch(message);
      if (value != null) {
        final v = int.parse(value.group(1)!);
        final range = RegExp(r'\((\d+)\s*-\s*(\d+)\s*bpm\)', caseSensitive: false).firstMatch(message);
        if (range == null) {
          return AlertSummary(headline: 'Heart rate out of range', reading: '$v bpm');
        }
        final lo = int.parse(range.group(1)!);
        final hi = int.parse(range.group(2)!);
        final direction = v > hi ? 'high' : (v < lo ? 'low' : 'out of range');
        return AlertSummary(headline: 'Heart rate $direction', reading: '$v bpm', context: 'safe range $lo–$hi');
      }
    }

    if (title.contains('oxygen') || message.toLowerCase().contains('spo2')) {
      final value = RegExp(r'(\d+)\s*%').firstMatch(message);
      if (value != null) {
        final minimum = RegExp(r'minimum\s*\((\d+)\s*%\)', caseSensitive: false).firstMatch(message);
        return AlertSummary(
          headline: 'Blood oxygen low',
          reading: '${value.group(1)}%',
          context: minimum == null ? null : 'safe ${minimum.group(1)}% and above',
        );
      }
    }

    if (title.contains('fall')) {
      return AlertSummary(headline: 'Fall detected', context: message.isEmpty ? null : message);
    }

    return AlertSummary(headline: alert.title, context: message.isEmpty ? null : message);
  }
}

class _LiveFall extends StatelessWidget {
  final AppPalette palette;
  final bool contacting;
  final bool resetting;
  final VoidCallback onCallPatient;
  final VoidCallback onMarkSafe;

  const _LiveFall({
    required this.palette,
    required this.contacting,
    required this.resetting,
    required this.onCallPatient,
    required this.onMarkSafe,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Plate(
      palette: p,
      fill: p.dangerWash,
      border: p.danger.withValues(alpha: 0.45),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Lamp(palette: p, state: LampState.danger, size: 14, breathe: true),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text('Fall detected', style: text.titleLarge!.copyWith(color: p.dangerInk)),
                ),
              ),
              const SizedBox(width: 8),
              Text('Active', style: text.bodySmall!.copyWith(color: p.inkSoft)),
            ],
          ),
          const SizedBox(height: 6),
          Text('The wristband detected a possible fall.', style: text.bodyMedium!.copyWith(color: p.ink)),
          const SizedBox(height: 18),
          EmergencyActions(
            palette: p,
            calling: contacting,
            clearing: resetting,
            onCall: onCallPatient,
            onMarkSafe: onMarkSafe,
          ),
        ],
      ),
    );
  }
}

/// Shown instead of an empty "Needs attention" group once everything has
/// been handled, so the first thing on the screen still answers the
/// question the caregiver came with.
class _NothingOpen extends StatelessWidget {
  final AppPalette palette;
  const _NothingOpen({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Plate(
      palette: p,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          // Neutral on purpose: this is a status, and the ward color never
          // reports one.
          Icon(Icons.done_all_rounded, color: p.inkSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Nothing needs your attention',
              style: Theme.of(context).textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// One plate per group, titled inside its own header row, rows divided by
/// hairlines.
class _AlertGroup extends StatelessWidget {
  final AppPalette palette;
  final String title;
  final int? count;
  final Widget? trailing;
  final List<Widget> children;

  const _AlertGroup({required this.palette, required this.title, required this.children, this.count, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    return Plate(
      palette: p,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // A trailing button brings its own padding; this lines its
            // label up with the rows' right edge.
            padding: trailing == null ? const EdgeInsets.fromLTRB(16, 16, 16, 4) : const EdgeInsets.fromLTRB(16, 6, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: text.titleSmall!.copyWith(color: p.zone)),
                  ),
                ),
                if (count != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(color: p.sunk, borderRadius: BorderRadius.circular(999)),
                    child: Text('$count', style: Care.figure(p, size: 14, weight: FontWeight.w600)),
                  ),
                ?trailing,
              ],
            ),
          ),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(indent: 16, endIndent: 16, color: p.hairline),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Housekeeping for the handled history, so it's set in the soft ink
/// rather than the ward color or red: red means a fall, and nothing here
/// is urgent.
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
        style: TextButton.styleFrom(foregroundColor: palette.inkSoft),
        icon: clearing
            ? SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: palette.inkFaint),
              )
            : const Icon(Icons.delete_sweep_outlined, size: 20),
        label: Text(clearing ? 'Clearing…' : 'Clear'),
      ),
    );
  }
}

/// An alert still waiting for the caregiver: its lamp, a headline, the
/// reading against its range, when it happened, and one clear action.
class _OpenAlertRow extends StatelessWidget {
  final AppPalette palette;
  final AlertEntry alert;
  final VoidCallback onAcknowledge;

  const _OpenAlertRow({required this.palette, required this.alert, required this.onAcknowledge});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final summary = AlertSummary.of(alert);
    final lamp = switch (alert.type) {
      'critical' => LampState.danger,
      'warning' => LampState.warn,
      _ => LampState.off,
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Lamp(palette: p, state: lamp, size: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(summary.headline, style: text.titleMedium),
                if (summary.reading != null || summary.context != null) ...[
                  const SizedBox(height: 4),
                  _ReadingLine(palette: p, summary: summary),
                ],
                const SizedBox(height: 4),
                Text(careEventTime(alert.timestamp), style: text.bodySmall),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: onAcknowledge,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.lens,
                      foregroundColor: p.onLens,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: const Text('Acknowledge'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "199 bpm · safe range 50–120": the reading in the figure face so the
/// number stands out, then what it's measured against.
class _ReadingLine extends StatelessWidget {
  final AppPalette palette;
  final AlertSummary summary;

  const _ReadingLine({required this.palette, required this.summary});

  @override
  Widget build(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyMedium!;
    final reading = summary.reading;
    final against = summary.context;
    if (reading == null) {
      return Text(against ?? '', maxLines: 3, overflow: TextOverflow.ellipsis, style: body);
    }
    // Only the digits take the figure face; the unit stays in the text
    // face so "199 bpm" doesn't open a monospaced gap.
    final parts = RegExp(r'^(\d+)\s*(.*)$').firstMatch(reading);
    final number = parts?.group(1) ?? reading;
    final unit = parts?.group(2) ?? '';
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: number,
            style: Care.figure(palette, size: 17, weight: FontWeight.w600),
          ),
          if (unit.isNotEmpty)
            TextSpan(
              text: unit == '%' ? unit : '\u00A0$unit',
              style: body.copyWith(color: palette.ink),
            ),
          if (against != null) TextSpan(text: '  ·  $against', style: body),
        ],
      ),
    );
  }
}

/// A handled alert: one quiet line — what it was and when.
class _DoneAlertRow extends StatelessWidget {
  final AppPalette palette;
  final AlertEntry alert;

  const _DoneAlertRow({required this.palette, required this.alert});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final summary = AlertSummary.of(alert);
    // A non-breaking space keeps a reading and its unit on one line.
    final reading = summary.reading?.replaceAll(' ', '\u00A0');
    final what = reading == null ? summary.headline : '${summary.headline} · $reading';

    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 20, color: p.inkFaint, semanticLabel: 'Acknowledged'),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    what,
                    style: text.bodyLarge!.copyWith(color: p.inkSoft, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(careEventTime(alert.timestamp), style: text.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

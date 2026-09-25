import 'package:flutter/material.dart';
import '../palette.dart';
import '../theme_data.dart';
import '../tokens.dart';
import '../typography.dart';
import 'figure.dart';
import 'window.dart';

/// One live reading in its own window, the stat tile of the system:
/// - its legend (glyph and name), and a raised Trend key when it opens one;
/// - the figure, large, with its unit on the baseline as a quiet note;
/// - the reading placed on its range groove;
/// - what that means, in words in the status ink, and the range itself.
class MwReadingWindow extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final String title;

  /// The figure, or "--" before the first reading.
  final String value;
  final String unit;
  final LedState state;
  final String status;
  final String range;
  final Widget scale;

  /// Opens the reading's trend. Without it the window promises nothing.
  final VoidCallback? onTap;

  const MwReadingWindow({
    super.key,
    required this.palette,
    required this.icon,
    required this.title,
    required this.value,
    required this.unit,
    required this.state,
    required this.status,
    required this.range,
    required this.scale,
    this.onTap,
  });

  static const String placeholder = '--';

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final empty = value == placeholder;
    return Semantics(
      button: onTap != null,
      hint: onTap == null ? null : 'Shows the $title trend',
      child: MwWindow(
        palette: p,
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(Mw.gutter, Mw.space3, Mw.space3, Mw.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The glyph and the Trend key share a row, so the name below
            // them has the window's whole width and never breaks mid-word.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  ExcludeSemantics(child: Icon(icon, size: Mw.legendIcon + 2, color: p.inkSoft)),
                  const Spacer(),
                  if (onTap != null) _TrendKey(palette: p, onPressed: onTap!),
                ],
              ),
            ),
            Text(title, style: text.titleSmall),
            const SizedBox(height: Mw.space1),
            // Scales down rather than clipping when a large font setting
            // meets a three-digit reading.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  // The placeholder is for the eye; the status line already
                  // says "No reading yet" to a screen reader.
                  ExcludeSemantics(
                    excluding: empty,
                    child: MwFigure(
                      text: value,
                      style: MwType.figure(p, size: Mw.readingFigure, color: empty ? p.inkFaint : p.ink),
                    ),
                  ),
                  // A unit beside a dash would read as a reading of nothing.
                  if (!empty) ...[
                    // "%" sets close, as in "98%"; a word unit takes a space.
                    SizedBox(width: unit == '%' ? 2 : 6),
                    Text(unit, style: MwType.unit(p)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: Mw.space2),
            Padding(padding: const EdgeInsets.only(right: Mw.space1), child: scale),
            const SizedBox(height: Mw.space2),
            // The status in words, in its status ink. No indicator light
            // here: the bead on the groove above already shows it in colour.
            Text(status, style: text.labelMedium!.copyWith(color: p.ledInk(state))),
            const SizedBox(height: Mw.space1),
            Text(range, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// The small key that opens a reading's trend, with its legend printed on
/// it the way a base unit's keys are labelled.
class _TrendKey extends StatelessWidget {
  final AppPalette palette;
  final VoidCallback onPressed;

  const _TrendKey({required this.palette, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FilledButton(
        onPressed: onPressed,
        style: MwKeys.of(
          face: palette.face,
          legend: palette.accent,
          lipColor: palette.lip,
          minimumSize: const Size(40, 40),
          padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
          textStyle: Theme.of(context).textTheme.labelMedium,
        ).copyWith(
          // The whole window is the touch target for its trend; this key
          // only shows where it leads, so it needn't reserve its own 48dp.
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text('Trend'), Icon(Icons.chevron_right_rounded, size: 20)],
        ),
      ),
    );
  }
}

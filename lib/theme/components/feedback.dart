import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../mediwrist_logo.dart';
import '../molding.dart';
import '../palette.dart';
import '../theme_data.dart';
import '../tokens.dart';
import 'window.dart';

/// Nothing to show yet: a glyph pressed into a small well, a plain title
/// and what will make the space fill in, with the one thing to do about it
/// when there is one. No illustration.
class MwEmptyNotice extends StatelessWidget {
  final AppPalette palette;
  final String title;
  final String message;
  final IconData icon;

  /// A key under the words, outside their merged reading so it stays its
  /// own stop for a screen reader.
  final Widget? action;

  const MwEmptyNotice({
    super.key,
    required this.palette,
    required this.title,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MwGlyphWell(palette: palette, icon: icon),
          const SizedBox(width: Mw.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: Mw.space1),
                Text(title, style: text.titleSmall),
                const SizedBox(height: Mw.space1),
                Text(message, style: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
    return MwWindow(
      palette: palette,
      child: action == null
          ? words
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                words,
                const SizedBox(height: Mw.space4),
                action!,
              ],
            ),
    );
  }
}

/// A glyph pressed into a small round well of the body: what leads an
/// empty state, and a row that names a thing rather than a status.
class MwGlyphWell extends StatelessWidget {
  final AppPalette palette;
  final IconData icon;
  final Color? color;
  final Color? fill;
  final double size;

  const MwGlyphWell({super.key, required this.palette, required this.icon, this.color, this.fill, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: fill ?? palette.wellFill,
          shape: MwWellShape(radius: null, shade: palette.shade, glint: palette.glint),
        ),
        child: Icon(icon, size: size * 0.52, color: color ?? palette.inkSoft),
      ),
    );
  }
}

/// What a loading outline shows: a list of rows (alerts, the wristband,
/// the profile) or the trend chart.
enum LoadingShape { rows, chart }

/// Stream data hasn't arrived yet. A quiet outline of what's coming cut in
/// the groove tone: never an empty state, so a slow connection doesn't read
/// as "no alerts", and never a spinner, which reads as stuck. It breathes
/// slowly; with animations removed it simply holds.
class MwLoadingNotice extends StatefulWidget {
  final AppPalette palette;
  final String label;
  final LoadingShape shape;

  const MwLoadingNotice({super.key, required this.palette, required this.label, this.shape = LoadingShape.rows});

  @override
  State<MwLoadingNotice> createState() => _MwLoadingNoticeState();
}

class _MwLoadingNoticeState extends State<MwLoadingNotice> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: Mw.breath, value: 1);
  late final Animation<double> _opacity = Tween<double>(
    begin: 0.45,
    end: 1,
  ).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Mw.reduceMotion(context)) {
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
        decoration: BoxDecoration(color: p.groove, borderRadius: BorderRadius.circular(height / 2)),
      ),
    );

    final outline = switch (widget.shape) {
      LoadingShape.rows => Column(
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: Mw.space6),
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(color: p.groove, shape: BoxShape.circle),
                ),
                const SizedBox(width: Mw.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(i == 1 ? 0.5 : 0.66, 14),
                      const SizedBox(height: Mw.space2),
                      bar(0.36, 12),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      LoadingShape.chart => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(0.44, 14),
          const SizedBox(height: Mw.space4),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: Mw.space4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(0.7, 12),
                      const SizedBox(height: Mw.space2),
                      bar(0.5, 22),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Mw.space4),
          Container(
            height: 180,
            decoration: BoxDecoration(color: p.groove, borderRadius: Mw.radius(Mw.wellRadius)),
          ),
        ],
      ),
    };

    return MwWindow(
      palette: p,
      child: Semantics(
        label: widget.label,
        child: ExcludeSemantics(
          child: FadeTransition(opacity: _opacity, child: outline),
        ),
      ),
    );
  }
}

/// The moment between sign-in and the first screen while the account is
/// checked: the brand plaque on the body and a slim bar running in a
/// groove, so the wait reads as the unit starting up rather than stuck.
class MwHoldingScreen extends StatelessWidget {
  final AppPalette palette;

  const MwHoldingScreen({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: mwOverlayStyle(p),
      child: Scaffold(
        backgroundColor: p.body,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Mw.gutter),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MediWristLogo(height: 64),
                const SizedBox(height: Mw.space5),
                Text(
                  'Opening MediWrist…',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: p.bodyInkSoft),
                ),
                const SizedBox(height: Mw.space4),
                SizedBox(
                  width: 112,
                  height: 8,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: p.groove,
                      shape: MwWellShape(radius: null, shade: p.shade, depth: 1.5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.all(Radius.circular(2)),
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          color: p.accent,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    ),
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

enum SnackTone { info, error }

/// Transient feedback. Errors take the red key's colour so they're never
/// mistaken for a confirmation; everything else is the ink strip.
void showMwSnack(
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
      content: Text(
        message,
        style: error ? Theme.of(context).snackBarTheme.contentTextStyle?.copyWith(color: Colors.white) : null,
      ),
      backgroundColor: error ? palette.dangerKey : palette.ink,
      action: action,
      duration: duration,
    ),
  );
}

/// Asks before logging out. Logging out also stops this phone's background
/// fall monitoring, so it may never happen on one stray tap. Returns true
/// when the caregiver confirms.
Future<bool> confirmCareLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Log Out?'),
      content: const Text('This phone will stop checking for falls in the background until you sign in again.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
      ],
    ),
  );
  return confirmed == true;
}

/// Asks before opening the wristband's setup network: while it's open the
/// band sends no readings or falls (a fall is sent once it's back).
Future<bool> confirmWristbandSetup(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Open the Setup Network?'),
      content: const Text(
        'The wristband stops sending readings and falls until you save a change, or for up to 5 minutes. '
        'A fall it detects meanwhile is sent once it’s back.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Open')),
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
      title: const Text('Clear Acknowledged Alerts?'),
      content: const Text('They’ll be removed from the alert log for good. Alerts that still need attention stay.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Clear')),
      ],
    ),
  );
  return confirmed == true;
}

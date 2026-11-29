import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../care_format.dart';
import '../device_link.dart';
import '../theme/mediwrist_theme.dart';
import '../vitals_service.dart';

/// The wristband's own health: battery as a ring gauge (the band's own
/// shape, moulded like the status ring) with when it last reported and a
/// Refresh key beside that time, then signal, then Wristband Setup, which
/// asks the band to open its setup network (Wi-Fi and account). Pulling the
/// page down asks for a fresh report too.
class DeviceView extends StatelessWidget {
  final AppPalette palette;
  final DeviceHealth device;
  final bool loading;
  final bool syncing;

  /// Whether the band is really there now. The stored flag and signal are
  /// only the band's last words, so they're shown only while it is.
  final DeviceLink link;

  /// Asks the wristband for a fresh report; completes once the request is
  /// written, which is when the pull-down indicator lets go.
  final Future<void> Function() onRequestSync;

  /// Asks the band to open its setup network. Without it the window is left out.
  final Future<void> Function()? onRequestSetup;
  final bool requestingSetup;

  /// The phone's clock, for how long ago a setup was asked for.
  final DateTime? now;

  const DeviceView({
    super.key,
    required this.palette,
    required this.device,
    required this.loading,
    required this.syncing,
    this.link = DeviceLink.connected,
    required this.onRequestSync,
    this.onRequestSetup,
    this.requestingSetup = false,
    this.now,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    Widget page(Widget child) => RefreshIndicator(
      onRefresh: onRequestSync,
      color: p.accent,
      backgroundColor: p.face,
      child: SingleChildScrollView(
        // Pull-down works even when the page is shorter than the screen.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: Mw.page,
        child: child,
      ),
    );

    // Before the first report there is one thing to say and one thing to
    // do, so it is one window.
    if (!device.hasData && !loading) {
      return page(
        MwEmptyNotice(
          palette: p,
          icon: Icons.watch_outlined,
          title: 'No Battery Report Yet',
          message: 'Battery and signal will show here once the wristband sends them.',
          action: FilledButton.icon(
            onPressed: syncing ? null : onRequestSync,
            icon: syncing ? _Spinner(palette: p) : const Icon(Icons.sync_rounded),
            label: Text(syncing ? 'Refreshing…' : 'Refresh status'),
          ),
        ),
      );
    }

    return page(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!device.hasData)
            MwLoadingNotice(palette: p, label: 'Loading wristband status')
          else ...[
            _BatteryWindow(palette: p, device: device, syncing: syncing, onRequestSync: onRequestSync),
            const SizedBox(height: Mw.stackGap),
            _SignalWindow(palette: p, device: device, link: link),
            if (onRequestSetup != null) ...[
              const SizedBox(height: Mw.stackGap),
              _SetupWindow(
                palette: p,
                device: device,
                state: wristbandSetup(device, now ?? DateTime.now()),
                requesting: requestingSetup,
                onRequestSetup: onRequestSetup!,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  final AppPalette palette;
  const _Spinner({required this.palette});

  @override
  Widget build(BuildContext context) =>
      SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: palette.inkFaint));
}

/// Battery: the ring beside what it means, side by side while the words
/// keep a readable column, stacked otherwise. Under an engraved rule, when
/// the band last reported and the key that asks it to report again, the
/// same footer the Vitals status panel has.
class _BatteryWindow extends StatelessWidget {
  final AppPalette palette;
  final DeviceHealth device;
  final bool syncing;
  final Future<void> Function() onRequestSync;

  const _BatteryWindow({
    required this.palette,
    required this.device,
    required this.syncing,
    required this.onRequestSync,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final reported = device.batteryPercent;
    final battery = reported ?? 0;
    final good = battery > 20;
    final state = good ? LedState.safe : LedState.warn;
    final message = reported == null
        ? 'This wristband does not report its charge.'
        : good
        ? 'Battery level is good.'
        : 'Battery low. Charge the wristband soon.';
    final lastSync = device.lastSync;

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MwStrokeGlyph(kind: MwGlyphKind.battery, size: Mw.legendIcon + 2, color: p.inkSoft),
            const SizedBox(width: Mw.space2),
            Text('Battery', style: text.titleSmall),
          ],
        ),
        const SizedBox(height: Mw.space2),
        // The ring already shows the charge in its status colour.
        Text(message, style: text.bodyMedium!.copyWith(color: reported == null ? p.inkSoft : p.ledInk(state))),
      ],
    );

    final footer = Wrap(
      alignment: lastSync == null ? WrapAlignment.end : WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Mw.space3,
      children: [
        // A time written with words ("Yesterday, 9:14 PM") reads in the text
        // face, as it does on the Alerts tab.
        // With a battery level but no time, say nothing rather than "not
        // reported" beside a reading that plainly was.
        if (lastSync != null) Text('Updated ${careEventTime(lastSync, seconds: true)}', style: text.bodySmall),
        TextButton.icon(
          onPressed: syncing ? null : onRequestSync,
          icon: syncing ? _Spinner(palette: p) : const Icon(Icons.sync_rounded, size: 20),
          label: Text(syncing ? 'Refreshing…' : 'Refresh'),
        ),
      ],
    );

    return MwWindow(
      palette: p,
      padding: const EdgeInsets.fromLTRB(Mw.gutter, Mw.gutter, Mw.space2, Mw.space1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: Mw.space3),
            child: Semantics(
              label: reported == null ? 'Battery. $message' : 'Battery $battery percent. $message',
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (reported == null) return words;
                  final ring = _BatteryRing(palette: p, percent: battery, state: state);
                  final scale = MediaQuery.textScalerOf(context).scale(1);
                  if (constraints.maxWidth - _BatteryRing.size - 20 < 150 * scale) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExcludeSemantics(child: ring),
                        const SizedBox(height: Mw.space4),
                        words,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      ExcludeSemantics(child: ring),
                      const SizedBox(width: Mw.space5),
                      Expanded(child: words),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: Mw.space3),
          Padding(
            padding: const EdgeInsets.only(right: Mw.space3),
            child: MwEngravedRule(palette: p),
          ),
          footer,
        ],
      ),
    );
  }
}

/// The charge as a ring in a moulded channel, filled clockwise from the top
/// in the status colour, with the figure inside. The arc is the data.
class _BatteryRing extends StatelessWidget {
  final AppPalette palette;
  final int percent;
  final LedState state;

  const _BatteryRing({required this.palette, required this.percent, required this.state});

  static const double size = 116;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: (percent / 100).clamp(0.0, 1.0)),
        duration: Mw.motion(context, Mw.stateChange),
        curve: Mw.settle,
        builder: (context, fraction, child) => CustomPaint(
          painter: _RingPainter(
            palette: p,
            // The amber alone is too pale to read as a graphic on a light
            // window; low charge is drawn in its ink.
            arc: state == LedState.warn ? p.warnInk : p.safe,
            fraction: fraction,
          ),
          child: child,
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  MwFigure(text: '$percent', style: MwType.figure(p, size: 32)),
                  const SizedBox(width: 2),
                  Text('%', style: MwType.unit(p)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final AppPalette palette;
  final Color arc;
  final double fraction;

  _RingPainter({required this.palette, required this.arc, required this.fraction});

  static const _channel = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - _channel / 2 - 1;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _channel
        ..color = p.groove,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r + _channel / 2 - 0.75),
      math.pi * 1.1,
      math.pi * 0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = p.shade,
    );
    if (fraction > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2,
        math.pi * 2 * fraction,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _channel - 5
          ..strokeCap = StrokeCap.round
          ..color = arc,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.arc != arc || old.fraction != fraction || old.palette != palette;
}

/// Signal: its legend, whether the band is connected beside an indicator
/// that says the same, and the strength set to the right. At large text
/// sizes the strength moves under the name rather than squeezing both.
class _SignalWindow extends StatelessWidget {
  final AppPalette palette;
  final DeviceHealth device;
  final DeviceLink link;

  const _SignalWindow({required this.palette, required this.device, required this.link});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final live = link == DeviceLink.connected;
    final linkRow = Row(
      children: [
        MwLed(palette: p, state: live ? LedState.safe : LedState.off, size: 9),
        const SizedBox(width: Mw.space2),
        Flexible(
          child: Text(
            switch (link) {
              DeviceLink.connected => 'Connected',
              DeviceLink.disconnected => 'Not connected',
              DeviceLink.silent => 'Not reporting',
            },
            style: text.labelMedium,
          ),
        ),
      ],
    );
    final legend = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MwStrokeGlyph(kind: MwGlyphKind.signal, size: Mw.legendIcon + 2, color: p.inkSoft),
        const SizedBox(width: Mw.space2),
        Text('Signal', style: text.titleSmall),
      ],
    );
    final strength = live ? (device.signalStrength ?? 'Unknown') : 'No Signal';

    return MwWindow(
      palette: p,
      child: MergeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 280) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  legend,
                  const SizedBox(height: Mw.space2),
                  Text(strength, style: MwType.figure(p, size: 22)),
                  const SizedBox(height: Mw.space2),
                  linkRow,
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
                      linkRow,
                    ],
                  ),
                ),
                const SizedBox(width: Mw.space3),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(strength, textAlign: TextAlign.end, style: MwType.figure(p, size: 22)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Changing the band's Wi-Fi or account without reaching its BOOT button:
/// the app asks, the band opens its own Wi-Fi, and this phone joins it.
class _SetupWindow extends StatelessWidget {
  final AppPalette palette;
  final DeviceHealth device;
  final WristbandSetup state;
  final bool requesting;
  final Future<void> Function() onRequestSetup;

  const _SetupWindow({
    required this.palette,
    required this.device,
    required this.state,
    required this.requesting,
    required this.onRequestSetup,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final network = device.setupNetwork ?? 'MediWrist-…';
    final waiting = requesting || state == WristbandSetup.asked;

    final message = switch (state) {
      WristbandSetup.idle =>
        'Change the wristband’s Wi-Fi, or link it to another account. It opens its own Wi-Fi for this phone to join.',
      WristbandSetup.asked => 'Asked the wristband. Its setup network opens within 20 seconds.',
      WristbandSetup.unanswered =>
        'The wristband didn’t answer. It only hears this while it’s online. You can also hold its BOOT button for 2 seconds.',
      WristbandSetup.open =>
        'In this phone’s Wi-Fi settings, join this network. The setup page opens by itself, or go to 192.168.4.1.',
    };

    return MwWindow(
      palette: p,
      padding: const EdgeInsets.fromLTRB(Mw.gutter, Mw.gutter, Mw.space2, Mw.space1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: Mw.space3),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.settings_outlined, size: Mw.legendIcon + 2, color: p.inkSoft),
                      const SizedBox(width: Mw.space2),
                      Flexible(child: Text('Wristband Setup', style: text.titleSmall)),
                    ],
                  ),
                  const SizedBox(height: Mw.space2),
                  if (state == WristbandSetup.open) ...[
                    Row(
                      children: [
                        MwLed(palette: p, state: LedState.warn, size: 9),
                        const SizedBox(width: Mw.space2),
                        Flexible(child: Text('Setup network open', style: text.labelMedium)),
                      ],
                    ),
                    const SizedBox(height: Mw.space3),
                    Text(network, style: MwType.figure(p, size: 22)),
                    const SizedBox(height: Mw.space1),
                    Text(
                      kWristbandSetupPassword.isEmpty ? 'No password' : 'Password: $kWristbandSetupPassword',
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: Mw.space3),
                  ],
                  Text(message, style: text.bodyMedium!.copyWith(color: p.inkSoft)),
                ],
              ),
            ),
          ),
          if (state != WristbandSetup.open) ...[
            const SizedBox(height: Mw.space3),
            Padding(
              padding: const EdgeInsets.only(right: Mw.space3),
              child: MwEngravedRule(palette: p),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: waiting ? null : onRequestSetup,
                icon: waiting ? _Spinner(palette: p) : const Icon(Icons.wifi_tethering_rounded, size: 20),
                label: Text(waiting ? 'Waiting for the wristband…' : 'Open setup network'),
              ),
            ),
          ] else
            const SizedBox(height: Mw.space3),
        ],
      ),
    );
  }
}

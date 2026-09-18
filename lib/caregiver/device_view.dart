import 'package:flutter/material.dart';
import '../care_theme.dart';
import '../care_widgets.dart';
import '../theme_palette.dart';
import '../vitals_service.dart';

/// The wristband's own health: battery as a bank of lamps whose lit count
/// is the charge, signal as a presence light, and a plain request for a
/// fresh status report.
class DeviceView extends StatelessWidget {
  final AppPalette palette;
  final DeviceHealth device;
  final bool loading;
  final bool syncing;
  final VoidCallback onRequestSync;

  const DeviceView({
    super.key,
    required this.palette,
    required this.device,
    required this.loading,
    required this.syncing,
    required this.onRequestSync,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      padding: Care.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!device.hasData)
            loading
                ? LoadingNotice(palette: p, label: 'Loading wristband status')
                : EmptyNotice(
                    palette: p,
                    title: 'Waiting for the wristband',
                    message: 'Battery and signal will show here once it connects.',
                  )
          else
            _WristbandPlate(palette: p, device: device),
          const SizedBox(height: Care.sectionGap),
          Plate(
            palette: p,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Refresh wristband status', style: text.titleMedium),
                const SizedBox(height: 6),
                Text('Ask the wristband to send its latest battery and signal readings.', style: text.bodyMedium),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: syncing ? null : onRequestSync,
                  icon: syncing
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: p.inkFaint),
                        )
                      : const Icon(Icons.sync_rounded),
                  label: Text(syncing ? 'Refreshing…' : 'Refresh status'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WristbandPlate extends StatelessWidget {
  final AppPalette palette;
  final DeviceHealth device;

  const _WristbandPlate({required this.palette, required this.device});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final battery = device.batteryPercent ?? 0;
    final good = battery > 20;
    final batteryState = good ? LampState.safe : LampState.warn;
    // Five segments, each worth 20%; any charge at all lights the first.
    final lit = (battery / 20).round().clamp(battery > 0 ? 1 : 0, 5);
    final lastSync = device.lastSync;

    return Plate(
      palette: p,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: Semantics(
              label: 'Battery $battery percent. ${good ? 'Battery level is good.' : 'Battery low. Charge the wristband soon.'}',
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(child: Text('Battery', style: text.titleSmall)),
                        FigureSwitcher(text: '$battery%', style: Care.figure(p, size: 28)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LampBank(palette: p, lit: lit, state: batteryState),
                    const SizedBox(height: 10),
                    Text(
                      good ? 'Battery level is good.' : 'Battery low. Charge the wristband soon.',
                      style: text.bodyMedium!.copyWith(color: p.lampInk(batteryState)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Divider(color: p.hairline),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Lamp(palette: p, state: device.connected ? LampState.safe : LampState.off, size: 10),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Signal', style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text(device.connected ? 'Connected' : 'Not connected', style: text.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(device.signalStrength ?? 'Unknown', textAlign: TextAlign.end, style: text.titleMedium),
                ),
              ],
            ),
          ),
          if (lastSync != null) ...[
            Divider(color: p.hairline),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text('Last updated', style: text.titleSmall),
                  // A time written with words ("Today, 9:14 PM") reads in the
                  // text face, as it does on the Alerts tab.
                  Text(careEventTime(lastSync), style: text.bodyMedium!.copyWith(color: p.inkSoft)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

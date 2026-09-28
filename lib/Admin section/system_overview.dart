import 'package:flutter/material.dart';
import '../admin_service.dart';
import '../care_errors.dart';
import 'call_light/care_theme.dart';
import 'call_light/care_widgets.dart';
import 'call_light/theme_palette.dart';
import 'admin_kit.dart';
import 'admin_theme.dart';

class SystemOverviewScreen extends StatefulWidget {
  const SystemOverviewScreen({super.key});

  @override
  State<SystemOverviewScreen> createState() => _SystemOverviewScreenState();
}

class _SystemOverviewScreenState extends State<SystemOverviewScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<List<PatientSummary>> _patients = _adminService.patientsStream();
  late final Stream<bool> _connection = _adminService.connectionStatusStream();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: _connection,
      builder: (context, connection) => StreamBuilder<List<PatientSummary>>(
        stream: _patients,
        builder: (context, patients) => OverviewView(
          palette: AdminPaletteScope.of(context),
          patients: patients.data,
          error: patients.hasError
              ? careErrorMessage(patients.error!, fallback: 'Couldn’t load patients. Check the connection and try again.')
              : null,
          databaseConnected: connection.data,
        ),
      ),
    );
  }
}

/// The console's first page answers the question staff open it with: does
/// anyone need attention right now? That comes first, lit in the lamp
/// colors the caregiver app uses, then the fleet in three figures, then
/// the database connection.
class OverviewView extends StatelessWidget {
  final AppPalette palette;

  /// Null until the first snapshot arrives.
  final List<PatientSummary>? patients;
  final String? error;

  /// Null until the connection has reported.
  final bool? databaseConnected;

  const OverviewView({
    super.key,
    required this.palette,
    required this.patients,
    required this.databaseConnected,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final list = patients;
    return AdminPage(
      children: [
        if (error != null)
          AdminErrorNotice(palette: p, message: error!)
        else if (list == null)
          LoadingNotice(palette: p, label: 'Loading patients')
        else ...[
          _AttentionHeadline(palette: p, patients: list),
          const SizedBox(height: Care.stackGap),
          _Figures(palette: p, patients: list),
          if (_needingAttention(list).isNotEmpty) ...[
            const SizedBox(height: Care.sectionGap),
            SectionHeader('Needs attention', palette: p),
            PlateRows(
              palette: p,
              children: [for (final patient in _needingAttention(list)) _AttentionRow(palette: p, patient: patient)],
            ),
          ],
        ],
        const SizedBox(height: Care.sectionGap),
        SectionHeader('Database', palette: p),
        _DatabasePlate(palette: p, connected: databaseConnected),
      ],
    );
  }
}

bool _hasFall(PatientSummary p) => p.deviceStatus == 'Danger';

/// Falls first, then the most open alerts.
List<PatientSummary> _needingAttention(List<PatientSummary> patients) {
  final flagged = [
    for (final p in patients)
      if (_hasFall(p) || p.unresolvedAlertCount > 0) p,
  ];
  flagged.sort((a, b) {
    final fall = (_hasFall(b) ? 1 : 0) - (_hasFall(a) ? 1 : 0);
    return fall != 0 ? fall : b.unresolvedAlertCount - a.unresolvedAlertCount;
  });
  return flagged;
}

String _plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';

class _AttentionHeadline extends StatelessWidget {
  final AppPalette palette;
  final List<PatientSummary> patients;

  const _AttentionHeadline({required this.palette, required this.patients});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final falls = patients.where(_hasFall).length;
    final withAlerts = patients.where((x) => x.unresolvedAlertCount > 0).length;

    final (LampState lamp, String title, String detail) = switch ((falls, withAlerts)) {
      (> 0, _) => (
        LampState.danger,
        falls == 1 ? 'Fall detected' : '$falls falls detected',
        'Check the patients listed under Needs attention.',
      ),
      (_, > 0) => (
        LampState.warn,
        '${_plural(withAlerts, 'patient has', 'patients have')} open alerts',
        'Their caregivers haven’t acknowledged them yet.',
      ),
      _ when patients.isEmpty => (LampState.off, 'No patients yet', 'Patients appear here once they register.'),
      _ => (LampState.safe, 'Nothing needs attention', 'No falls and no open alerts.'),
    };

    return Plate(
      palette: p,
      fill: lamp == LampState.danger ? p.dangerWash : null,
      border: lamp == LampState.danger ? p.danger.withValues(alpha: 0.45) : null,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Lamp(palette: p, state: lamp, size: 14, breathe: true),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleLarge!.copyWith(color: lamp == LampState.danger ? p.dangerInk : p.ink)),
                  const SizedBox(height: 4),
                  Text(detail, style: text.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Three figures on one plate: side by side where there's room, stacked
/// as label-and-figure rows on a phone.
class _Figures extends StatelessWidget {
  final AppPalette palette;
  final List<PatientSummary> patients;

  const _Figures({required this.palette, required this.patients});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final online = patients.where((x) => x.deviceConnected).length;
    final openAlerts = patients.fold<int>(0, (sum, x) => sum + x.unresolvedAlertCount);
    final figures = [
      ('Patients', '${patients.length}', null),
      ('Wristbands online', '$online', 'of ${patients.length}'),
      ('Open alerts', '$openAlerts', null),
    ];

    return Plate(
      palette: p,
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, box) {
          final roomy = box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 520;
          if (roomy) {
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < figures.length; i++) ...[
                    if (i > 0) VerticalDivider(width: 1, color: p.hairline, indent: 16, endIndent: 16),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(figures[i].$1, style: text.bodyMedium),
                            const SizedBox(height: 8),
                            _Figure(palette: p, value: figures[i].$2, unit: figures[i].$3, size: 32),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }
          return Column(
            children: [
              for (var i = 0; i < figures.length; i++) ...[
                if (i > 0) Divider(indent: 16, endIndent: 16, height: 1, color: p.hairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      Expanded(child: Text(figures[i].$1, style: text.bodyLarge)),
                      const SizedBox(width: 12),
                      _Figure(palette: p, value: figures[i].$2, unit: figures[i].$3, size: 22),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final AppPalette palette;
  final String value;
  final String? unit;
  final double size;

  const _Figure({required this.palette, required this.value, required this.unit, required this.size});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: value, style: Care.figure(palette, size: size)),
          if (unit != null)
            TextSpan(text: ' $unit', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _AttentionRow extends StatelessWidget {
  final AppPalette palette;
  final PatientSummary patient;

  const _AttentionRow({required this.palette, required this.patient});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final fall = _hasFall(patient);
    final alerts = patient.unresolvedAlertCount;
    final reason = [
      if (fall) 'Fall detected',
      if (alerts > 0) _plural(alerts, 'open alert', 'open alerts'),
    ].join(', ');
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Lamp(palette: p, state: fall ? LampState.danger : LampState.warn, size: 12),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(patient.displayName, style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(reason, style: text.bodyMedium!.copyWith(color: p.lampInk(fall ? LampState.danger : LampState.warn))),
                  if (patient.contactNumber.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(patient.contactNumber, style: text.bodySmall),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DatabasePlate extends StatelessWidget {
  final AppPalette palette;
  final bool? connected;

  const _DatabasePlate({required this.palette, required this.connected});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final (title, detail) = switch (connected) {
      true => ('Connected', 'Readings and alerts arrive live.'),
      false => ('Reconnecting', 'Figures on this page may be out of date until the connection returns.'),
      null => ('Checking the connection', 'This takes a moment after opening the console.'),
    };
    return Plate(
      palette: p,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Lamp(palette: p, state: connected == true ? LampState.safe : LampState.off, size: 12),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Realtime database: $title', style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(detail, style: text.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

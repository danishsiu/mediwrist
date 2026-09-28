import 'package:flutter/material.dart';
import '../admin_service.dart';
import '../care_errors.dart';
import 'call_light/care_theme.dart';
import 'call_light/care_widgets.dart';
import 'call_light/theme_palette.dart';
import 'admin_kit.dart';
import 'admin_theme.dart';

class DeviceFleetScreen extends StatefulWidget {
  const DeviceFleetScreen({super.key});

  @override
  State<DeviceFleetScreen> createState() => _DeviceFleetScreenState();
}

class _DeviceFleetScreenState extends State<DeviceFleetScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<List<PatientSummary>> _patients = _adminService.patientsStream();

  Future<void> _confirmUnlink(PatientSummary patient) async {
    final palette = AdminPaletteScope.of(context);
    final confirmed = await confirmAdminAction(
      context,
      palette,
      title: 'Unlink wristband?',
      message:
          'This disconnects ${patient.displayName}’s wristband. It will need to be paired again to reconnect. '
          'The patient’s account and history are kept.',
      confirmLabel: 'Unlink',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await _adminService.unlinkDevice(patient.uid);
      if (mounted) showCareSnack(context, palette, '${patient.displayName}’s wristband was unlinked');
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          palette,
          careErrorMessage(e, fallback: 'Couldn’t unlink the wristband. Try again.'),
          tone: SnackTone.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PatientSummary>>(
      stream: _patients,
      builder: (context, snapshot) => DeviceFleetView(
        palette: AdminPaletteScope.of(context),
        patients: snapshot.data,
        error: snapshot.hasError
            ? careErrorMessage(snapshot.error!, fallback: 'Couldn’t load wristbands. Check the connection and try again.')
            : null,
        onUnlink: _confirmUnlink,
      ),
    );
  }
}

/// Every patient's wristband: whether it's connected, its charge, and the
/// one admin action on it.
class DeviceFleetView extends StatelessWidget {
  final AppPalette palette;

  /// Null until the first snapshot arrives.
  final List<PatientSummary>? patients;
  final String? error;
  final ValueChanged<PatientSummary> onUnlink;

  const DeviceFleetView({super.key, required this.palette, required this.patients, required this.onUnlink, this.error});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final list = patients;
    final online = list?.where((x) => x.deviceConnected).length ?? 0;
    return AdminPage(
      children: [
        if (error != null)
          AdminErrorNotice(palette: p, message: error!)
        else if (list == null)
          LoadingNotice(palette: p, label: 'Loading wristbands')
        else if (list.isEmpty)
          EmptyNotice(
            palette: p,
            title: 'No wristbands yet',
            message: 'A patient’s wristband is listed here once they register.',
          )
        else ...[
          SectionHeader('$online of ${list.length} wristbands online', palette: p),
          PlateRows(
            palette: p,
            children: [for (final patient in list) _DeviceRow(palette: p, patient: patient, onUnlink: () => onUnlink(patient))],
          ),
        ],
      ],
    );
  }
}

class _DeviceRow extends StatelessWidget {
  final AppPalette palette;
  final PatientSummary patient;
  final VoidCallback onUnlink;

  const _DeviceRow({required this.palette, required this.patient, required this.onUnlink});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final online = patient.deviceConnected;
    final battery = patient.batteryPercent;
    final status = [
      online ? 'Online' : 'Offline',
      battery == null ? 'Battery unknown' : '$battery% battery',
    ].join(' · ');
    // The start of the account ID is enough to match a row to the
    // Firebase console.
    final id = patient.uid.length > 12 ? '${patient.uid.substring(0, 12)}…' : patient.uid;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Lamp(palette: p, state: online ? LampState.safe : LampState.off, size: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(patient.displayName, style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(status, style: text.bodyMedium!.copyWith(color: online ? p.safeInk : p.inkSoft)),
                  const SizedBox(height: 2),
                  Text(id, style: Care.figure(p, size: 13, weight: FontWeight.w400, color: p.inkFaint)),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Unlink ${patient.displayName}’s wristband',
            onPressed: onUnlink,
            color: p.inkSoft,
            icon: const Icon(Icons.link_off_rounded),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../admin_service.dart';
import '../care_errors.dart';
import 'call_light/care_theme.dart';
import 'call_light/care_widgets.dart';
import 'call_light/theme_palette.dart';
import 'admin_kit.dart';
import 'admin_theme.dart';

class UsersLinksScreen extends StatefulWidget {
  const UsersLinksScreen({super.key});

  @override
  State<UsersLinksScreen> createState() => _UsersLinksScreenState();
}

class _UsersLinksScreenState extends State<UsersLinksScreen> {
  final AdminService _adminService = AdminService();
  late final Stream<List<PatientSummary>> _patients = _adminService.patientsStream();
  late final Stream<Map<String, bool>> _admins = _adminService.adminsMapStream();
  final _uidController = TextEditingController();
  bool _grantingByUid = false;

  AppPalette get _palette => AdminPaletteScope.of(context);

  @override
  void dispose() {
    _uidController.dispose();
    super.dispose();
  }

  Future<void> _toggleAdmin(String uid, bool makeAdmin) async {
    // UC 10.0 Alternative Flow: block an admin from revoking their own
    // structural admin rights, to prevent an account lockout.
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (!makeAdmin && uid == currentUid) {
      showCareSnack(context, _palette, 'You can’t revoke your own admin access. It would lock you out.', tone: SnackTone.error);
      return;
    }

    final confirmed = await confirmAdminAction(
      context,
      _palette,
      title: makeAdmin ? 'Grant admin access?' : 'Revoke admin access?',
      message: makeAdmin
          ? 'This person will be able to see every patient’s data and change system settings.'
          : 'This person will lose admin access and go back to a regular account.',
      confirmLabel: makeAdmin ? 'Grant' : 'Revoke',
      destructive: !makeAdmin,
    );
    if (!confirmed) return;

    try {
      await _adminService.setAdminStatus(uid, makeAdmin);
      if (mounted) showCareSnack(context, _palette, makeAdmin ? 'Admin access granted' : 'Admin access revoked');
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t update admin access. Try again.'),
          tone: SnackTone.error,
        );
      }
    }
  }

  Future<void> _grantByUid() async {
    final uid = _uidController.text.trim();
    if (uid.isEmpty) {
      showCareSnack(context, _palette, 'Paste the user’s UID first.');
      return;
    }
    setState(() => _grantingByUid = true);
    try {
      await _adminService.setAdminStatus(uid, true);
      if (mounted) {
        showCareSnack(context, _palette, 'Admin access granted');
        _uidController.clear();
      }
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t grant admin access. Check the UID and try again.'),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _grantingByUid = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PatientSummary>>(
      stream: _patients,
      builder: (context, patients) => StreamBuilder<Map<String, bool>>(
        stream: _admins,
        builder: (context, admins) => UsersLinksView(
          palette: _palette,
          patients: patients.data,
          error: patients.hasError
              ? careErrorMessage(patients.error!, fallback: 'Couldn’t load patients. Check the connection and try again.')
              : null,
          admins: admins.data ?? const {},
          currentUid: FirebaseAuth.instance.currentUser?.uid,
          uidController: _uidController,
          granting: _grantingByUid,
          onGrantByUid: _grantByUid,
          onToggleAdmin: _toggleAdmin,
        ),
      ),
    );
  }
}

/// Everyone registered in MediWrist, whether their wristband is linked,
/// and who can open this console.
class UsersLinksView extends StatelessWidget {
  final AppPalette palette;

  /// Null until the first snapshot arrives.
  final List<PatientSummary>? patients;
  final String? error;
  final Map<String, bool> admins;
  final String? currentUid;
  final TextEditingController uidController;
  final bool granting;
  final VoidCallback onGrantByUid;
  final void Function(String uid, bool makeAdmin) onToggleAdmin;

  const UsersLinksView({
    super.key,
    required this.palette,
    required this.patients,
    required this.admins,
    required this.currentUid,
    required this.uidController,
    required this.granting,
    required this.onGrantByUid,
    required this.onToggleAdmin,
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
          LoadingNotice(palette: p, label: 'Loading people')
        else if (list.isEmpty)
          EmptyNotice(
            palette: p,
            title: 'No one has registered yet',
            message: 'People appear here after they create a MediWrist account and open the app.',
          )
        else ...[
          SectionHeader('People', palette: p),
          PlateRows(
            palette: p,
            children: [
              for (final patient in list)
                _PersonRow(
                  palette: p,
                  patient: patient,
                  isAdmin: admins[patient.uid] == true,
                  isSelf: patient.uid == currentUid,
                  onToggleAdmin: onToggleAdmin,
                ),
            ],
          ),
        ],
        const SizedBox(height: Care.sectionGap),
        SectionHeader('Grant admin access by UID', palette: p),
        _GrantByUid(palette: p, controller: uidController, granting: granting, onGrant: onGrantByUid),
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  final AppPalette palette;
  final PatientSummary patient;
  final bool isAdmin;
  final bool isSelf;
  final void Function(String uid, bool makeAdmin) onToggleAdmin;

  const _PersonRow({
    required this.palette,
    required this.patient,
    required this.isAdmin,
    required this.isSelf,
    required this.onToggleAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final name = patient.displayName;
    final locked = isSelf && isAdmin;
    final details = [
      if (isAdmin) 'Admin',
      patient.deviceConnected ? 'Wristband linked' : 'No wristband linked',
    ].join(' · ');

    final action = TextButton(
      onPressed: locked ? null : () => onToggleAdmin(patient.uid, !isAdmin),
      style: TextButton.styleFrom(foregroundColor: isAdmin ? p.inkSoft : p.zone),
      child: Text(isAdmin ? 'Revoke admin' : 'Make admin'),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Initial(palette: p, name: name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: name),
                            if (isSelf) TextSpan(text: '  (you)', style: text.bodyMedium),
                          ],
                        ),
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(details, style: text.bodyMedium),
                      const SizedBox(height: 2),
                      Text(
                        patient.contactNumber.isEmpty ? 'No contact number' : patient.contactNumber,
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: locked ? Tooltip(message: 'You can’t revoke your own admin access', child: action) : action,
          ),
        ],
      ),
    );
  }
}

/// The person's initial on a recessed tile, like the caregiver profile's.
class _Initial extends StatelessWidget {
  final AppPalette palette;
  final String name;

  const _Initial({required this.palette, required this.name});

  @override
  Widget build(BuildContext context) {
    const size = 40.0;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: palette.sunk, borderRadius: Care.tileRadius(size)),
        child: Text(
          name.isEmpty ? '?' : name.characters.first.toUpperCase(),
          style: Theme.of(context).textTheme.titleMedium!.copyWith(color: palette.inkSoft),
        ),
      ),
    );
  }
}

class _GrantByUid extends StatelessWidget {
  final AppPalette palette;
  final TextEditingController controller;
  final bool granting;
  final VoidCallback onGrant;

  const _GrantByUid({required this.palette, required this.controller, required this.granting, required this.onGrant});

  @override
  Widget build(BuildContext context) {
    return Plate(
      palette: palette,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'For accounts that haven’t opened MediWrist yet, so they aren’t listed above. '
            'Copy the UID from Authentication in the Firebase console.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: controller,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: granting ? null : (_) => onGrant(),
            decoration: const InputDecoration(labelText: 'User UID', prefixIcon: Icon(Icons.badge_outlined)),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: granting ? null : onGrant,
              child: Text(granting ? 'Granting…' : 'Grant admin access'),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../admin_service.dart';
import '../app_theme.dart';

class users_links extends StatefulWidget {
  const users_links({super.key});

  @override
  State<users_links> createState() => _UsersLinksState();
}

class _UsersLinksState extends State<users_links> {
  final AdminService _adminService = AdminService();
  final _uidController = TextEditingController();
  bool _grantingByUid = false;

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot revoke your own admin access — this would lock you out.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.adminSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(makeAdmin ? 'Grant Admin Access?' : 'Revoke Admin Access?', style: const TextStyle(color: AppColors.adminTextPrimary)),
        content: Text(
          makeAdmin
              ? 'This user will gain full access to every patient\'s data and system controls.'
              : 'This user will lose admin access and return to a regular account.',
          style: TextStyle(color: AppColors.adminTextSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: makeAdmin ? AppColors.violet : AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(makeAdmin ? 'Grant' : 'Revoke', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _adminService.setAdminStatus(uid, makeAdmin);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(makeAdmin ? 'Admin access granted' : 'Admin access revoked'), backgroundColor: AppColors.violet),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update admin access: $e'), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }

  Future<void> _grantByUid() async {
    final uid = _uidController.text.trim();
    if (uid.isEmpty) return;
    setState(() => _grantingByUid = true);
    try {
      await _adminService.setAdminStatus(uid, true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Admin access granted'), backgroundColor: AppColors.violet),
        );
        _uidController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to grant admin access: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _grantingByUid = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Users & Links', style: AppText.theme.headlineLarge?.copyWith(color: AppColors.adminTextPrimary)),
          const SizedBox(height: 4),
          Text('View users and device links, and manage admin access.', style: AppText.theme.bodyMedium?.copyWith(color: AppColors.adminTextSecondary)),
          const SizedBox(height: 24),

          // --- Grant admin by UID (covers users not yet showing below) ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.adminSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.admin_panel_settings_outlined, color: AppColors.violet, size: 20),
                    const SizedBox(width: 8),
                    Text('Grant Admin by User UID', style: TextStyle(color: AppColors.adminTextPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'For accounts that haven\'t used the MediWrist app yet (so they don\'t appear in the list below). Find their UID under Authentication in the Firebase Console.',
                  style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _uidController,
                        style: const TextStyle(color: AppColors.adminTextPrimary, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Paste user UID here',
                          hintStyle: TextStyle(color: AppColors.adminTextMuted),
                          filled: true,
                          fillColor: AppColors.adminSurfaceAlt,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.violet.withValues(alpha: 0.15), foregroundColor: AppColors.violet, elevation: 0),
                      onPressed: _grantingByUid ? null : _grantByUid,
                      child: _grantingByUid
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.violet))
                          : const Text('Grant'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          StreamBuilder<List<PatientSummary>>(
            stream: _adminService.patientsStream(),
            builder: (context, patientSnapshot) {
              if (patientSnapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: AppColors.violet)),
                );
              }

              if (patientSnapshot.hasError) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.adminSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  child: Text('Failed to load patients: ${patientSnapshot.error}', style: const TextStyle(color: AppColors.danger)),
                );
              }

              final patients = patientSnapshot.data ?? [];

              if (patients.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.adminSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.adminBorder),
                  ),
                  child: Center(
                    child: Text('No registered patients yet', style: TextStyle(color: AppColors.adminTextSecondary)),
                  ),
                );
              }

              return StreamBuilder<Map<String, bool>>(
                stream: _adminService.adminsMapStream(),
                builder: (context, adminSnapshot) {
                  final admins = adminSnapshot.data ?? {};

                  return Container(
                    decoration: BoxDecoration(
                      color: AppColors.adminSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.adminBorder),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: patients.length,
                      separatorBuilder: (context, index) => Divider(color: AppColors.adminBorder, height: 1),
                      itemBuilder: (context, index) {
                        final patient = patients[index];
                        final hasDevice = patient.deviceConnected;
                        final isAdmin = admins[patient.uid] == true;
                        final isSelf = patient.uid == currentUid;

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.violet.withValues(alpha: 0.15),
                                child: Text(
                                  patient.displayName.isNotEmpty ? patient.displayName[0].toUpperCase() : '?',
                                  style: const TextStyle(color: AppColors.violet, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(patient.displayName, style: const TextStyle(color: AppColors.adminTextPrimary, fontWeight: FontWeight.bold)),
                                        if (isSelf) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.violet.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Text('You', style: TextStyle(color: AppColors.violet, fontSize: 10, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      patient.contactNumber.isEmpty ? 'No contact number on file' : patient.contactNumber,
                                      style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: hasDevice ? AppColors.violet.withValues(alpha: 0.15) : AppColors.adminSurfaceAlt,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  hasDevice ? 'Linked' : 'Not Linked',
                                  style: TextStyle(color: hasDevice ? AppColors.violet : AppColors.adminTextSecondary, fontSize: 11, fontWeight: FontWeight.w500),
                                ),
                              ),
                              Tooltip(
                                message: isSelf && isAdmin ? 'You cannot revoke your own admin access' : '',
                                child: TextButton(
                                  onPressed: (isSelf && isAdmin) ? null : () => _toggleAdmin(patient.uid, !isAdmin),
                                  style: TextButton.styleFrom(
                                    backgroundColor: isAdmin ? AppColors.danger.withValues(alpha: 0.15) : AppColors.adminSurfaceAlt,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    disabledBackgroundColor: AppColors.adminSurfaceAlt.withValues(alpha: 0.5),
                                  ),
                                  child: Text(
                                    isAdmin ? 'Revoke Admin' : 'Make Admin',
                                    style: TextStyle(
                                      color: (isSelf && isAdmin) ? AppColors.adminTextMuted : (isAdmin ? AppColors.danger : AppColors.adminTextSecondary),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../admin_service.dart';
import '../app_theme.dart';

class device_fleet extends StatefulWidget {
  const device_fleet({super.key});

  @override
  State<device_fleet> createState() => _DeviceFleetState();
}

class _DeviceFleetState extends State<device_fleet> {
  final AdminService _adminService = AdminService();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Device Fleet', style: AppText.theme.headlineLarge?.copyWith(color: AppColors.adminTextPrimary)),
          const SizedBox(height: 4),
          Text('Manage and monitor hardware terminal statuses.', style: AppText.theme.bodyMedium?.copyWith(color: AppColors.adminTextSecondary)),
          const SizedBox(height: 24),
          StreamBuilder<List<PatientSummary>>(
            stream: _adminService.patientsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: AppColors.violet)),
                );
              }

              if (snapshot.hasError) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.adminSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
                  ),
                  child: Text('Failed to load devices: ${snapshot.error}', style: const TextStyle(color: AppColors.danger)),
                );
              }

              final patients = snapshot.data ?? [];

              if (patients.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppColors.adminSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.adminBorder),
                  ),
                  child: Center(
                    child: Text('No devices registered yet', style: TextStyle(color: AppColors.adminTextSecondary)),
                  ),
                );
              }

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
                    final isOnline = patient.deviceConnected;
                    final hasBattery = patient.batteryPercent != null;

                    return Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.violet.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.watch_rounded, color: AppColors.violet, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(patient.displayName, style: const TextStyle(color: AppColors.adminTextPrimary, fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 2),
                                Text(
                                  patient.uid.length > 12 ? '${patient.uid.substring(0, 12)}...' : patient.uid,
                                  style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(shape: BoxShape.circle, color: isOnline ? AppColors.safe : AppColors.danger),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(isOnline ? 'Online' : 'Offline', style: TextStyle(color: isOnline ? AppColors.safe : AppColors.adminTextSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              hasBattery
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.battery_full_rounded, color: AppColors.adminTextSecondary, size: 13),
                                        const SizedBox(width: 3),
                                        Text('${patient.batteryPercent}%', style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 11)),
                                      ],
                                    )
                                  : Text('No battery data', style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 11)),
                            ],
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            tooltip: 'Unlink Device',
                            icon: const Icon(Icons.link_off_rounded, color: AppColors.danger, size: 20),
                            onPressed: () => _confirmUnlink(context, patient),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _confirmUnlink(BuildContext context, PatientSummary patient) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.adminSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Unlink Device?', style: TextStyle(color: AppColors.adminTextPrimary)),
        content: Text(
          'This will disconnect ${patient.displayName}\'s wristband. The device will need to be re-paired to reconnect. This does not delete the patient\'s account or history.',
          style: TextStyle(color: AppColors.adminTextSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: AppColors.adminTextSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Unlink', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _adminService.unlinkDevice(patient.uid);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${patient.displayName}\'s device has been unlinked')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to unlink device: $e'), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }
}

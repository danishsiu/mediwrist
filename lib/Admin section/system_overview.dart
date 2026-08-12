import 'package:flutter/material.dart';
import '../admin_service.dart';
import '../app_theme.dart';

class system_overview extends StatefulWidget {
  const system_overview({super.key});

  @override
  State<system_overview> createState() => _SystemOverviewState();
}

class _SystemOverviewState extends State<system_overview> {
  final AdminService _adminService = AdminService();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('System Overview', style: AppText.theme.headlineLarge?.copyWith(color: AppColors.adminTextPrimary)),
          const SizedBox(height: 4),
          Text('Real-time metrics and system operational status.', style: AppText.theme.bodyMedium?.copyWith(color: AppColors.adminTextSecondary)),
          const SizedBox(height: 16),

          // A single compact strip instead of three tall cards — same
          // three numbers, a fraction of the vertical space.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.adminSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: StreamBuilder<List<PatientSummary>>(
              stream: _adminService.patientsStream(),
              builder: (context, snapshot) {
                final patients = snapshot.data ?? [];
                final totalPatients = patients.length;
                final onlineDevices = patients.where((p) => p.deviceConnected).length;
                final unresolvedAlerts = patients.fold<int>(0, (sum, p) => sum + p.unresolvedAlertCount);
                final narrow = MediaQuery.of(context).size.width < 600;

                final tiles = [
                  _buildMetricTile(
                    icon: Icons.biotech_rounded,
                    label: 'Patients',
                    value: '$totalPatients',
                    sub: '$onlineDevices online',
                    color: AppColors.violet,
                  ),
                  StreamBuilder<bool>(
                    stream: _adminService.connectionStatusStream(),
                    builder: (context, connSnapshot) {
                      final connected = connSnapshot.data ?? false;
                      return _buildMetricTile(
                        icon: Icons.cloud_done_rounded,
                        label: 'Realtime DB',
                        value: connected ? 'Live' : 'Connecting',
                        sub: connected ? 'Connected' : 'Reconnecting',
                        color: connected ? AppColors.safe : AppColors.warning,
                      );
                    },
                  ),
                  _buildMetricTile(
                    icon: Icons.warning_amber_rounded,
                    label: 'Alerts',
                    value: unresolvedAlerts == 0 ? 'None' : '$unresolvedAlerts',
                    sub: unresolvedAlerts == 0 ? 'All clear' : 'Needs review',
                    color: unresolvedAlerts == 0 ? AppColors.safe : AppColors.warning,
                  ),
                ];

                if (narrow) {
                  return Column(
                    children: [
                      for (int i = 0; i < tiles.length; i++) ...[
                        tiles[i],
                        if (i != tiles.length - 1) Divider(color: AppColors.adminBorder, height: 1),
                      ],
                    ],
                  );
                }

                return Row(
                  children: [
                    for (int i = 0; i < tiles.length; i++) ...[
                      Expanded(child: tiles[i]),
                      if (i != tiles.length - 1) Container(width: 1, height: 40, color: AppColors.adminBorder),
                    ],
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.adminSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.analytics_outlined, color: AppColors.violet, size: 18),
                    const SizedBox(width: 8),
                    Text('Live Gateway Server Status', style: AppText.theme.titleLarge?.copyWith(fontSize: 14, color: AppColors.adminTextPrimary)),
                  ],
                ),
                const SizedBox(height: 12),
                StreamBuilder<bool>(
                  stream: _adminService.connectionStatusStream(),
                  builder: (context, snapshot) {
                    final connected = snapshot.data ?? false;
                    return _buildStatusRow(
                      'Realtime Database Connection',
                      connected ? 'Connected' : 'Disconnected',
                      connected ? AppColors.safe : AppColors.danger,
                    );
                  },
                ),
                Divider(color: AppColors.adminBorder, height: 20),
                _buildStatusRow('Data Sync Method', 'Firebase onValue Stream', AppColors.violet),
                Divider(color: AppColors.adminBorder, height: 20),
                StreamBuilder<List<PatientSummary>>(
                  stream: _adminService.patientsStream(),
                  builder: (context, snapshot) {
                    final count = (snapshot.data ?? []).length;
                    return _buildStatusRow('Patients Under Monitoring', '$count', AppColors.adminTextPrimary);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String label,
    required String value,
    required String sub,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.adminTextPrimary),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$label · $sub',
                  style: const TextStyle(fontSize: 11, color: AppColors.adminTextSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.adminTextSecondary, fontSize: 13)),
        Text(
          value,
          style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ],
    );
  }
}

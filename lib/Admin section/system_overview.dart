import 'package:flutter/material.dart';
import '../admin_service.dart';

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
          const Text(
            'System Overview',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            'Real-time metrics and system operational status.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14),
          ),
          const SizedBox(height: 24),
          StreamBuilder<List<PatientSummary>>(
            stream: _adminService.patientsStream(),
            builder: (context, snapshot) {
              final patients = snapshot.data ?? [];
              final totalPatients = patients.length;
              final onlineDevices = patients.where((p) => p.deviceConnected).length;
              final unresolvedAlerts = patients.fold<int>(0, (sum, p) => sum + p.unresolvedAlertCount);

              return GridView.count(
                crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 1,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.4,
                children: [
                  _buildMetricCard(
                    icon: Icons.biotech_rounded,
                    title: 'Registered Patients',
                    value: '$totalPatients',
                    trend: '$onlineDevices device${onlineDevices == 1 ? '' : 's'} online',
                    color: Colors.cyan,
                  ),
                  StreamBuilder<bool>(
                    stream: _adminService.connectionStatusStream(),
                    builder: (context, connSnapshot) {
                      final connected = connSnapshot.data ?? false;
                      return _buildMetricCard(
                        icon: Icons.cloud_done_rounded,
                        title: 'Firebase Realtime DB',
                        value: connected ? 'Connected' : 'Connecting...',
                        trend: connected ? 'Live' : 'Reconnecting',
                        color: connected ? Colors.greenAccent : Colors.orangeAccent,
                      );
                    },
                  ),
                  _buildMetricCard(
                    icon: Icons.warning_amber_rounded,
                    title: 'Unresolved Alerts',
                    value: unresolvedAlerts == 0 ? 'None' : '$unresolvedAlerts Active',
                    trend: unresolvedAlerts == 0 ? 'All clear' : 'Requires review',
                    color: unresolvedAlerts == 0 ? Colors.greenAccent : Colors.orangeAccent,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.analytics_outlined, color: Colors.cyanAccent, size: 22),
                    SizedBox(width: 10),
                    Text(
                      'Live Gateway Server Status',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                StreamBuilder<bool>(
                  stream: _adminService.connectionStatusStream(),
                  builder: (context, snapshot) {
                    final connected = snapshot.data ?? false;
                    return _buildStatusRow(
                      'Realtime Database Connection',
                      connected ? 'Connected' : 'Disconnected',
                      connected ? Colors.greenAccent : Colors.redAccent,
                    );
                  },
                ),
                const Divider(color: Colors.white10, height: 24),
                _buildStatusRow('Data Sync Method', 'Firebase onValue Stream', Colors.cyanAccent),
                const Divider(color: Colors.white10, height: 24),
                StreamBuilder<List<PatientSummary>>(
                  stream: _adminService.patientsStream(),
                  builder: (context, snapshot) {
                    final count = (snapshot.data ?? []).length;
                    return _buildStatusRow('Patients Under Monitoring', '$count', Colors.white);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String title,
    required String value,
    required String trend,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              Text(
                trend,
                style: TextStyle(color: color.withValues(alpha: 0.8), fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: Colors.white38),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStatusRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 14)),
        Text(
          value,
          style: TextStyle(color: valueColor, fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ],
    );
  }
}
import 'package:flutter/material.dart';

class system_overview extends StatelessWidget {
  const system_overview({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome / Title Banner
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

          // 1. Grid of Metric Cards
          GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 600 ? 3 : 1,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.4,
            children: [
              _buildMetricCard(
                icon: Icons.biotech_rounded,
                title: 'Active Wearables',
                value: '1,248',
                trend: '+12% this week',
                color: Colors.cyan,
              ),
              _buildMetricCard(
                icon: Icons.cloud_done_rounded,
                title: 'Firebase Health',
                value: '99.98%',
                trend: 'Operational',
                color: Colors.greenAccent,
              ),
              _buildMetricCard(
                icon: Icons.warning_amber_rounded,
                title: 'System Alerts',
                value: '3 Active',
                trend: 'Requires review',
                color: Colors.orangeAccent,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // 2. Main System Health Glass Container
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
                _buildStatusRow('API Endpoint Response', '14ms', Colors.greenAccent),
                const Divider(color: Colors.white10, height: 24),
                _buildStatusRow('Database Sync Rate', 'Real-time Stream', Colors.cyanAccent),
                const Divider(color: Colors.white10, height: 24),
                _buildStatusRow('Memory Utilization', '42%', Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Metric Card Builder Helper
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

  // Gateway Status Row Builder Helper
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
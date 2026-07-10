import 'package:flutter/material.dart';

class device_fleet extends StatelessWidget {
  const device_fleet({super.key});

  @override
  Widget build(BuildContext context) {
    // Dummy device fleet list data
    final List<Map<String, String>> devices = [
      {'id': 'MW-9041', 'model': 'MediWrist Pro V2', 'status': 'Online', 'battery': '88%', 'user': 'John Doe'},
      {'id': 'MW-3112', 'model': 'MediWrist Slim', 'status': 'Online', 'battery': '94%', 'user': 'Sarah Connor'},
      {'id': 'MW-5541', 'model': 'MediWrist Pro V2', 'status': 'Offline', 'battery': '12%', 'user': 'Alex Mercer'},
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Device Fleet', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Manage and monitor hardware terminal statuses.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 24),

          // Glassmorphic List View Card
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: devices.length,
              separatorBuilder: (context, index) => const Divider(color: Colors.white10, height: 1),
              itemBuilder: (context, index) {
                final device = devices[index];
                bool isOnline = device['status'] == 'Online';

                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      // Hardware Icon Block
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.cyan.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.watch_rounded, color: Colors.cyan, size: 24),
                      ),
                      const SizedBox(width: 16),
                      // Core Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(device['id']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                            const SizedBox(height: 2),
                            Text('${device['model']} • Owner: ${device['user']}', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                          ],
                        ),
                      ),
                      // Status Badges
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: isOnline ? Colors.greenAccent : Colors.redAccent),
                              ),
                              const SizedBox(width: 6),
                              Text(device['status']!, style: TextStyle(color: isOnline ? Colors.greenAccent : Colors.white38, fontSize: 13, fontWeight: FontWeight.w500)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('🔋 ${device['battery']}', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}
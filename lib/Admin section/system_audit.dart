import 'package:flutter/material.dart';

class system_audit extends StatelessWidget {
  const system_audit({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> logs = [
      {'time': '23:14:02', 'type': 'AUTH', 'msg': 'Super Admin logged in from Windows terminal.'},
      {'time': '22:45:19', 'type': 'SYNC', 'msg': 'Device MW-9041 synced 42 health payload packets.'},
      {'time': '19:12:44', 'type': 'WARN', 'msg': 'Database read threshold reached 85% capacity.'},
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('System & Audit Logs', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Cryptographic immutable system operations trail tracker.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF020617).withValues(alpha: 0.6), // Ultra dark console theme block
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              itemBuilder: (context, index) {
                final log = logs[index];
                Color typeColor = log['type'] == 'WARN' ? Colors.orangeAccent : Colors.cyanAccent;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('[${log['time']}]', style: const TextStyle(fontFamily: 'Courier', color: Colors.white38)),
                      const SizedBox(width: 10),
                      Text('[${log['type']}]', style: TextStyle(fontFamily: 'Courier', color: typeColor, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(log['msg']!, style: const TextStyle(fontFamily: 'Courier', color: Colors.white38, fontSize: 13)),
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
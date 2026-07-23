import 'package:flutter/material.dart';
import '../audit_service.dart';

class system_audit extends StatefulWidget {
  const system_audit({super.key});

  @override
  State<system_audit> createState() => _SystemAuditState();
}

class _SystemAuditState extends State<system_audit> {
  final AuditService _auditService = AuditService();

  String _formatTime(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return "${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('System & Audit Logs', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Real-time system operations trail, sourced live from Firebase.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF020617).withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: StreamBuilder<List<AuditEntry>>(
              stream: _auditService.auditStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator(color: Colors.cyanAccent)),
                  );
                }

                if (snapshot.hasError) {
                  return Text('Failed to load audit log: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent));
                }

                final logs = snapshot.data ?? [];

                if (logs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('No audit events logged yet.', style: TextStyle(color: Colors.white38)),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    final log = logs[index];
                    Color typeColor = log.type == 'ALERT'
                        ? Colors.orangeAccent
                        : log.type == 'SYNC'
                        ? Colors.blueAccent
                        : Colors.cyanAccent;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('[${_formatTime(log.timestamp)}]', style: const TextStyle(fontFamily: 'Courier', color: Colors.white38)),
                          const SizedBox(width: 10),
                          Text('[${log.type}]', style: TextStyle(fontFamily: 'Courier', color: typeColor, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(log.message, style: const TextStyle(fontFamily: 'Courier', color: Colors.white38, fontSize: 13)),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import '../admin_service.dart';

class users_links extends StatefulWidget {
  const users_links({super.key});

  @override
  State<users_links> createState() => _UsersLinksState();
}

class _UsersLinksState extends State<users_links> {
  final AdminService _adminService = AdminService();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Users & Links', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Manage user system accounts and active peripheral profile maps.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 24),
          StreamBuilder<List<PatientSummary>>(
            stream: _adminService.patientsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator(color: Colors.cyanAccent)),
                );
              }

              if (snapshot.hasError) {
                return Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
                  ),
                  child: Text('Failed to load patients: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)),
                );
              }

              final patients = snapshot.data ?? [];

              if (patients.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                  child: const Center(
                    child: Text('No registered patients yet', style: TextStyle(color: Colors.white38)),
                  ),
                );
              }

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: patients.length,
                  separatorBuilder: (context, index) => const Divider(color: Colors.white10, height: 1),
                  itemBuilder: (context, index) {
                    final patient = patients[index];
                    final hasDevice = patient.deviceConnected;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF8A3FFC).withValues(alpha: 0.15),
                        child: Text(
                          patient.displayName.isNotEmpty ? patient.displayName[0].toUpperCase() : '?',
                          style: const TextStyle(color: Color(0xFFC6BFFF), fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(patient.displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        patient.contactNumber.isEmpty ? 'No contact number on file' : patient.contactNumber,
                        style: const TextStyle(color: Colors.white38, fontSize: 12),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: hasDevice ? Colors.cyan.withValues(alpha: 0.1) : Colors.white10,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          hasDevice ? 'Device Linked' : 'No Link',
                          style: TextStyle(color: hasDevice ? Colors.cyanAccent : Colors.white60, fontSize: 12, fontWeight: FontWeight.w500),
                        ),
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
}
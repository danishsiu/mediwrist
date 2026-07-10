import 'package:flutter/material.dart';

class users_links extends StatelessWidget {
  const users_links({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> users = [
      {'name': 'John Doe', 'email': 'john.d@gmail.com', 'role': 'Patient', 'linked': 'MW-9041'},
      {'name': 'Sarah Connor', 'email': 's.connor@sky.net', 'role': 'Patient', 'linked': 'MW-3112'},
      {'name': 'Dr. Alan Grant', 'email': 'grant@dino.org', 'role': 'Clinician', 'linked': 'None'},
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Users & Links', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Manage user system accounts and active peripheral profile maps.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 24),

          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: users.length,
              separatorBuilder: (context, index) => const Divider(color: Colors.white10, height: 1),
              itemBuilder: (context, index) {
                final user = users[index];
                bool hasLink = user['linked'] != 'None';

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF8A3FFC).withValues(alpha: 0.15),
                    child: Text(user['name']![0], style: const TextStyle(color: Color(0xFFC6BFFF), fontWeight: FontWeight.bold)),
                  ),
                  title: Text(user['name']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  subtitle: Text(user['email']!, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: hasLink ? Colors.cyan.withValues(alpha: 0.1) : Colors.white10,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      hasLink ? 'Linked: ${user['linked']}' : 'No Link',
                      style: TextStyle(color: hasLink ? Colors.cyanAccent : Colors.white60, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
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
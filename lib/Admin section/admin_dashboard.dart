import 'dart:ui';
import 'package:flutter/material.dart';
import 'system_overview.dart';
import 'device_fleet.dart';
import 'users_links.dart';
import 'system_audit.dart';


class AdminDashboard extends StatefulWidget {
  final VoidCallback onLogout;
  final String adminEmail;

  const AdminDashboard({
    super.key,
    required this.onLogout,
    required this.adminEmail,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Definition matching navItems
  final List<Map<String, dynamic>> _navItems = [
    {'label': 'Overview', 'icon': Icons.dashboard_customize_outlined},
    {'label': 'Device Fleet', 'icon': Icons.memory_outlined},
    {'label': 'Users & Links', 'icon': Icons.people_outline},
    {'label': 'System & Audit', 'icon': Icons.shield_outlined},
  ];

  Widget _renderView() {
    switch (_currentIndex) {
      case 0: return const system_overview();
      case 1: return const device_fleet();
      case 2: return const users_links();
      case 3: return const system_audit();
      default: return const system_overview();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Check screen width for responsiveness (Tailwind md break point is 768)
    bool isDesktop = MediaQuery.of(context).size.width >= 768;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF0F172A), // Tailwinds dark deep slate slate-900

      // Mobile Drawer menu (Sidebar Overlay)
      drawer: !isDesktop ? _buildDrawer() : null,

      // Mobile Top Header App Bar
      appBar: !isDesktop
          ? AppBar(
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        elevation: 0,
        flexibleSpace: ClipRect(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(color: Colors.transparent))),
        title: Row(
          children: [
            Image.asset('assets/images/logo.jpeg', width: 32, height: 32, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: Colors.cyan)),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('MediWrist', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                Text('Admin Console', style: TextStyle(fontSize: 10, color: Theme.of(context).primaryColor)),
              ],
            )
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.redAccent, size: 20),
            onPressed: widget.onLogout,
          ),
          IconButton(
            icon: const Icon(Icons.menu, color: Colors.white70),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
        ],
      )
          : null,

      body: Stack(
        children: [
          // 1. Background decorative blur blobs
          // Top Right Blur Blob
          Positioned(
            top: -100,
            right: -100,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
              child: Container(
                width: 500,
                height: 500,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.06),
                ),
              ),
            ),
          ),

          // Bottom Left Blur Blob
          Positioned(
            bottom: -100,
            left: -100,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
              child: Container(
                width: 400,
                height: 400,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue.withValues(alpha: 0.06),
                ),
              ),
            ),
          ),

          // 2. Structural Content Layout
          Row(
            children: [
              // Left Desktop Sidebar
              if (isDesktop) _buildDesktopSidebar(),

              // Dynamic Main View Content Area
              Expanded(
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: _renderView(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),

      // Mobile Bottom Tab Bar View Navigation
      bottomNavigationBar: !isDesktop
          ? Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 0.5)),
          color: const Color(0xFF1E293B).withValues(alpha: 0.8), // slate-800
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          selectedItemColor: Colors.cyanAccent,
          unselectedItemColor: Colors.white38,
          selectedLabelStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          unselectedLabelStyle: const TextStyle(fontSize: 10),
          items: _navItems.map((item) {
            return BottomNavigationBarItem(
              icon: Icon(item['icon'] as IconData, size: 20),
              label: item['label'].toString().split(' ')[0], // Truncates labels down nicely for mobile rows
            );
          }).toList(),
        ),
      )
          : null,
    );
  }

  // Desktop Component
  Widget _buildDesktopSidebar() {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.4), // glass slate mix
        border: Border(right: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 0.5)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Image.asset('assets/images/logo.jpeg', width: 44, height: 44, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: Colors.cyan, size: 40)),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('MediWrist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('Admin Console', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.38))),
                  ],
                )
              ],
            ),
          ),
          Divider(color: Colors.white.withValues(alpha: 0.1), height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                bool isActive = _currentIndex == index;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: InkWell(
                    onTap: () => setState(() => _currentIndex = index),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: isActive
                            ? const LinearGradient(colors: [Colors.cyan, Colors.blue])
                            : null,
                        color: isActive ? null : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Icon(_navItems[index]['icon'] as IconData, color: isActive ? Colors.black87 : Colors.white60, size: 20),
                          const SizedBox(width: 12),
                          Text(
                            _navItems[index]['label'].toString(),
                            style: TextStyle(
                                color: isActive ? Colors.black87 : Colors.white60,
                                fontWeight: isActive ? FontWeight.bold : FontWeight.normal
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _buildAdminProfileCard(),
        ],
      ),
    );
  }

  // Mobile Drawer Component
  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF1E293B),
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.1)))),
            child: Row(
              children: [
                Image.asset('assets/images/logo.jpeg', width: 40, height: 40, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: Colors.cyan)),
                const SizedBox(width: 12),
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MediWrist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    Text('Admin Console', style: TextStyle(fontSize: 12, color: Colors.white38)),
                  ],
                )
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                bool isActive = _currentIndex == index;
                return ListTile(
                  leading: Icon(_navItems[index]['icon'] as IconData, color: isActive ? Colors.cyanAccent : Colors.white60),
                  title: Text(_navItems[index]['label'], style: TextStyle(color: isActive ? Colors.white : Colors.white60)),
                  selected: isActive,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  selectedTileColor: Colors.white.withValues(alpha: 0.05),
                  onTap: () {
                    setState(() => _currentIndex = index);
                    Navigator.pop(context); // Auto-closes mobile drawer safely
                  },
                );
              },
            ),
          ),
          _buildAdminProfileCard(),
        ],
      ),
    );
  }

  // Profile Footer Area
  Widget _buildAdminProfileCard() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.03), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Logged in as', style: TextStyle(fontSize: 10, color: Colors.white38)),
                Text(widget.adminEmail, style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500, overflow: TextOverflow.ellipsis)),
                const SizedBox(height: 4),
                const Text('Super Admin', style: TextStyle(fontSize: 11, color: Colors.cyan, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent.withValues(alpha: 0.1), foregroundColor: Colors.redAccent, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              icon: const Icon(Icons.logout, size: 16),
              label: const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: widget.onLogout,
            ),
          )
        ],
      ),
    );
  }
}
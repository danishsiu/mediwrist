import 'dart:ui';
import 'package:flutter/material.dart';
import 'system_overview.dart';
import 'device_fleet.dart';
import 'users_links.dart';
import 'system_audit.dart';
import '../app_theme.dart';
import '../floating_nav_bar.dart';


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

  // Definition matching navItems — full labels for the desktop sidebar
  // and mobile drawer.
  final List<Map<String, dynamic>> _navItems = [
    {'label': 'Overview', 'icon': Icons.dashboard_customize_outlined},
    {'label': 'Device Fleet', 'icon': Icons.memory_outlined},
    {'label': 'Users & Links', 'icon': Icons.people_outline},
    {'label': 'System & Audit', 'icon': Icons.shield_outlined},
  ];

  // Shortened labels for the floating mobile nav bar, where space is tight.
  List<NavItem> get _mobileNavItems => _navItems
      .map((item) => NavItem(item['icon'] as IconData, item['label'].toString().split(' ')[0]))
      .toList();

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
      backgroundColor: Colors.transparent,

      // Mobile Drawer menu (Sidebar Overlay)
      drawer: !isDesktop ? _buildDrawer() : null,

      // Mobile Top Header App Bar
      appBar: !isDesktop
          ? AppBar(
        backgroundColor: AppColors.adminSurface.withValues(alpha: 0.75),
        elevation: 0,
        flexibleSpace: ClipRect(child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: Container(color: Colors.transparent))),
        title: Row(
          children: [
            Image.asset('assets/images/logo.jpeg', width: 32, height: 32, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: AppColors.violet)),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('MediWrist', style: AppText.theme.titleLarge?.copyWith(fontSize: 14, color: AppColors.adminTextPrimary)),
                Text('Admin Console', style: TextStyle(fontSize: 10, color: AppColors.violet.withValues(alpha: 0.9), fontWeight: FontWeight.w600)),
              ],
            )
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout, color: AppColors.danger, size: 20),
            onPressed: widget.onLogout,
          ),
          IconButton(
            tooltip: 'Open menu',
            icon: const Icon(Icons.menu, color: AppColors.adminTextSecondary),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
        ],
      )
          : null,

      body: Stack(
        children: [
          // Dark shell — keeps the violet brand accent but on a deep,
          // near-black ground so the admin console reads distinctly from
          // the light patient app.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.adminBgAlt,
                  AppColors.adminBg,
                  Color(0xFF080612),
                ],
                stops: [0.0, 0.45, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // 1. Background decorative blur blobs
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
                  color: AppColors.violet.withValues(alpha: 0.16),
                ),
              ),
            ),
          ),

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
                  color: const Color(0xFF4FD1C5).withValues(alpha: 0.08),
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

      // Mobile Bottom Nav — shared floating pill nav, same as the patient app.
      bottomNavigationBar: !isDesktop
          ? SafeArea(
        top: false,
        minimum: EdgeInsets.zero,
        child: FloatingNavBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: _mobileNavItems,
          darkMode: true,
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
        color: AppColors.adminSurface.withValues(alpha: 0.85),
        border: Border(right: BorderSide(color: AppColors.adminBorder, width: 0.5)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              children: [
                Image.asset('assets/images/logo.jpeg', width: 44, height: 44, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: AppColors.violet, size: 40)),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MediWrist', style: AppText.theme.titleLarge?.copyWith(color: AppColors.adminTextPrimary)),
                    Text('Admin Console', style: AppText.theme.labelSmall?.copyWith(color: AppColors.adminTextSecondary)),
                  ],
                )
              ],
            ),
          ),
          Divider(color: AppColors.adminBorder, height: 1),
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
                            ? const LinearGradient(colors: [AppColors.violet, Color(0xFF6D28D9)])
                            : null,
                        color: isActive ? null : Colors.transparent,
                      ),
                      child: Row(
                        children: [
                          Icon(_navItems[index]['icon'] as IconData, color: isActive ? Colors.white : AppColors.adminTextSecondary, size: 20),
                          const SizedBox(width: 12),
                          Text(
                            _navItems[index]['label'].toString(),
                            style: TextStyle(
                                color: isActive ? Colors.white : AppColors.adminTextSecondary,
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
      backgroundColor: AppColors.adminSurface,
      child: Column(
        children: [
          DrawerHeader(
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.adminBorder))),
            child: Row(
              children: [
                Image.asset('assets/images/logo.jpeg', width: 40, height: 40, errorBuilder: (_, __, ___) => const Icon(Icons.favorite, color: AppColors.violet)),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('MediWrist', style: AppText.theme.titleLarge?.copyWith(color: AppColors.adminTextPrimary)),
                    Text('Admin Console', style: AppText.theme.labelSmall?.copyWith(color: AppColors.adminTextSecondary)),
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
                  leading: Icon(_navItems[index]['icon'] as IconData, color: isActive ? AppColors.violet : AppColors.adminTextSecondary),
                  title: Text(_navItems[index]['label'], style: TextStyle(color: isActive ? AppColors.adminTextPrimary : AppColors.adminTextSecondary)),
                  selected: isActive,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  selectedTileColor: AppColors.violet.withValues(alpha: 0.15),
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
            decoration: BoxDecoration(color: AppColors.adminSurfaceAlt, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.adminBorder)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Logged in as', style: AppText.theme.labelSmall?.copyWith(color: AppColors.adminTextSecondary)),
                Text(widget.adminEmail, style: TextStyle(fontSize: 13, color: AppColors.adminTextPrimary, fontWeight: FontWeight.w500, overflow: TextOverflow.ellipsis)),
                const SizedBox(height: 4),
                const Text('Super Admin', style: TextStyle(fontSize: 11, color: AppColors.violet, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger.withValues(alpha: 0.1), foregroundColor: AppColors.danger, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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

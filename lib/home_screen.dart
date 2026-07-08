import 'package:fl_chart/fl_chart.dart';
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  Timer? _vitalsTimer;

  // Real-time responsive sensor mock values matching your layout goals
  int _heartRate = 77;
  int _spo2 = 98;
  String _motionStatus = 'Normal';
  String _deviceStatus = 'Safe';
  bool _hasActiveAlert = false;
  String _lastUpdatedTime = "5:37:55 PM";

  @override
  void initState() {
    super.initState();
    _vitalsTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      final random = Random();
      final now = DateTime.now();

      setState(() {
        _heartRate = 74 + random.nextInt(6); // Keep it around Figma's 77 range
        _spo2 = 97 + random.nextInt(3);
        if (_spo2 > 100) _spo2 = 100;

        String period = now.hour >= 12 ? 'PM' : 'AM';
        int hour12 = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
        _lastUpdatedTime = "${hour12.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} $period";

        // Dynamic alert trigger mechanism
        if (random.nextInt(15) == 0) {
          _motionStatus = 'Fall Detected';
          _deviceStatus = 'Danger';
          _hasActiveAlert = true;
        } else if (!_hasActiveAlert) {
          _motionStatus = 'Normal';
          _deviceStatus = 'Safe';
        }
      });
    });
  }

  @override
  void dispose() {
    _vitalsTimer?.cancel();
    super.dispose();
  }

  void _dismissAlert() {
    setState(() {
      _motionStatus = 'Normal';
      _deviceStatus = 'Safe';
      _hasActiveAlert = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? "nukman.muslim@student.gmi.edu.my";

    final List<Widget> pages = [
      _buildLiveMonitorTab(),
      _buildTrendsTab(),
      _buildAlertsTab(),
      _buildDeviceHealthTab(),
    ];

    return Scaffold(
      body: Container(
        // Replicating your beautiful smooth background gradient across all screens
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE8E5FF), Color(0xFFD6D1FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            // 1. Top Utility Navigation Bar Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
              color: Colors.white.withValues(alpha: 0.6), // Translucent glass header bar style
              child: Row(
                children: [
                  Image.asset(
                    'assets/logo.png', // Fallback container styling provided if assets missing
                    width: 28,
                    height: 28,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.blur_circular, color: Color(0xFF8A3FFC)),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userEmail,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1E1B4B), fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8E5FF),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Health Monitor',
                          style: TextStyle(fontSize: 10, color: Color(0xFF8A3FFC), fontWeight: FontWeight.bold),
                        ),
                      )
                    ],
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => FirebaseAuth.instance.signOut(),
                    icon: const Icon(Icons.logout, size: 16, color: Color(0xFF8A3FFC)),
                    label: const Text('Logout', style: TextStyle(color: Color(0xFF8A3FFC), fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),

            // Core Application Panel Views
            Expanded(child: pages[_currentIndex]),
          ],
        ),
      ),

      // Sticky Bottom Navigation Tabs Matching Figma Theme Colors
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 16)],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF8A3FFC),
          unselectedItemColor: const Color(0xFF8B85B2),
          backgroundColor: Colors.white,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.insights_rounded), label: 'Live Monitor'),
            BottomNavigationBarItem(icon: Icon(Icons.trending_up_rounded), label: 'Trends'),
            BottomNavigationBarItem(icon: Icon(Icons.notifications_active_outlined), label: 'Alerts'),
            BottomNavigationBarItem(icon: Icon(Icons.developer_board), label: 'Device Health'),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: LIVE MONITOR SCREEN ---
  Widget _buildLiveMonitorTab() {
    final bool isDanger = _deviceStatus == 'Danger';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Live Vitals Monitor',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Real-time device data and health metrics',
                    style: TextStyle(color: Color(0xFF6E6A9A), fontSize: 14),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)],
                ),
                child: const Row(
                  children: [
                    Icon(Icons.wifi, color: Color(0xFF8A3FFC), size: 16),
                    SizedBox(width: 8),
                    Text('Connected to Device', style: TextStyle(color: Color(0xFF1E1B4B), fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 28),

          // 2. Full-Width Glassmorphic Status Bar Layout
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: isDanger ? const Color(0xFFFFEBEB).withValues(alpha: 0.8) : Colors.white.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDanger ? Colors.redAccent.withValues(alpha: 0.4) : const Color(0xFFC6BFFF).withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Device Status', style: TextStyle(color: isDanger ? Colors.red[800] : const Color(0xFF00B074), fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text(
                      isDanger ? '⚠️ Fall Warning Triggered' : 'Safe',
                      style: TextStyle(color: isDanger ? Colors.red[900] : const Color(0xFF00B074), fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.access_time, color: isDanger ? Colors.red[700] : const Color(0xFF00B074), size: 16),
                    const SizedBox(width: 6),
                    Text('Last updated: $_lastUpdatedTime', style: TextStyle(color: isDanger ? Colors.red[700] : const Color(0xFF00B074), fontSize: 13, fontWeight: FontWeight.w500)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // 3. Grid Metrics Dashboard Row
          LayoutBuilder(
            builder: (context, constraints) {
              double cardWidth = (constraints.maxWidth - 48) / 3;
              if (constraints.maxWidth < 800) cardWidth = constraints.maxWidth;

              final cards = [
                _buildFigmaCard('Heart Rate', '$_heartRate', 'BPM', 'Normal range', const Color(0xFFFF5B5B), const Color(0xFFFFEBEB), Icons.favorite_rounded),
                _buildFigmaCard('Blood Oxygen', '$_spo2', '%', 'Optimal level', const Color(0xFF8A3FFC), const Color(0xFFF0EDFF), Icons.waves_rounded),
                _buildFigmaCard('Motion Status', _motionStatus, '', isDanger ? 'Fall alert' : 'No fall detected', const Color(0xFF00D284), const Color(0xFFE2F9EE), Icons.bolt_rounded),
              ];

              return constraints.maxWidth < 800
                  ? Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 20), child: c)).toList())
                  : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: cards.map((c) => SizedBox(width: cardWidth, child: c)).toList());
            },
          ),
        ],
      ),
    );
  }

  // Custom Metric Card Component mirroring layout parameters explicitly
  Widget _buildFigmaCard(String title, String mainValue, String unit, String bottomLabel, Color accentColor, Color iconBg, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.01), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF8B85B2), fontWeight: FontWeight.w600, fontSize: 14)),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: accentColor, size: 22),
              )
            ],
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(text: mainValue, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                if (unit.isNotEmpty) ...[
                  const TextSpan(text: ' '),
                  TextSpan(text: unit, style: TextStyle(fontSize: 15, color: Colors.grey[500], fontWeight: FontWeight.w500)),
                ]
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            height: 5,
            decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(10)),
          ),
          const SizedBox(height: 10),
          Text(bottomLabel, style: const TextStyle(color: Color(0xFF8B85B2), fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // --- TAB 2: TRENDS SCREEN ---
  int _selectedTrendTab = 0; // 0 for Heart Rate, 1 for SpO2

  Widget _buildTrendsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vitals Trends',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)),
          ),
          const SizedBox(height: 4),
          const Text(
            'Review historical metrics and pattern tracking data logs',
            style: TextStyle(color: Color(0xFF6E6A9A), fontSize: 14),
          ),
          const SizedBox(height: 28),

          // Figma Toggle Selector Bar (Heart Rate / Oxygen Level)
          Row(
            children: [
              _buildTrendToggleButton('Heart Rate', 0, Icons.favorite_rounded, const Color(0xFFFF5B5B)),
              const SizedBox(width: 16),
              _buildTrendToggleButton('Oxygen Level', 1, Icons.waves_rounded, const Color(0xFF8A3FFC)),
            ],
          ),
          const SizedBox(height: 28),

          // Figma Style Graph Display Card Container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.01), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedTrendTab == 0 ? 'Heart Rate Pattern (Last 6 Hours)' : 'Blood Oxygen Stability Tracking',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B), fontSize: 16),
                ),
                const SizedBox(height: 32),

                // Line Chart Area using fl_chart
                SizedBox(
                  height: 300,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16.0, left: 0.0),
                    child: LineChart(
                      _selectedTrendTab == 0 ? _getHeartRateChartData() : _getOxygenChartData(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrendToggleButton(String label, int index, IconData icon, Color accentColor) {
    final bool isSelected = _selectedTrendTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTrendTab = index),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? accentColor : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6)],
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : accentColor, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: isSelected ? Colors.white : const Color(0xFF1E1B4B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Styled Data sets matching your Figma visual line layouts
  LineChartData _getHeartRateChartData() {
    return LineChartData(
      gridData: const FlGridData(show: true, drawVerticalLine: false),
      titlesData: _getChartTitles(),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: const [
            FlSpot(0, 72), FlSpot(1, 75), FlSpot(2, 88),
            FlSpot(3, 77), FlSpot(4, 82), FlSpot(5, 79)
          ],
          isCurved: true,
          color: const Color(0xFFFF5B5B),
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFFFF5B5B).withValues(alpha: 0.1)
          ),
        ),
      ],
    );
  }

  LineChartData _getOxygenChartData() {
    return LineChartData(
      gridData: const FlGridData(show: true, drawVerticalLine: false),
      titlesData: _getChartTitles(),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: const [
            FlSpot(0, 98), FlSpot(1, 99), FlSpot(2, 97),
            FlSpot(3, 98), FlSpot(4, 98), FlSpot(5, 99)
          ],
          isCurved: true,
          color: const Color(0xFF8A3FFC),
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(
              show: true,
              color: const Color(0xFF8A3FFC).withValues(alpha: 0.1)
          ),
        ),
      ],
    );
  }

  FlTitlesData _getChartTitles() {
    return FlTitlesData(
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (value, meta) {
            const hours = ['12 PM', '1 PM', '2 PM', '3 PM', '4 PM', '5 PM'];
            if (value.toInt() >= 0 && value.toInt() < hours.length) {
              return Text(hours[value.toInt()], style: const TextStyle(color: Color(0xFF8B85B2), fontSize: 11));
            }
            return const Text('');
          },
        ),
      ),
    );
  }

  // --- TAB 3: ALERTS LOG VIEW (FIGMA SCREEN 5) ---
  Widget _buildAlertsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'System Notifications',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track critical hardware emergency warnings and vital threshold flags',
            style: TextStyle(color: Color(0xFF6E6A9A), fontSize: 14),
          ),
          const SizedBox(height: 28),

          // Core Notifications List Frame
          Column(
            children: [
              // 1. Critical Fall Notification Card (Conditional Live Simulation Highlight)
              if (_hasActiveAlert) ...[
                _buildFigmaNotificationCard(
                  title: 'Fall Detection Emergency Alert Triggered',
                  subtitle: 'A high-impact motion profile has been registered by your wristband device accelerometer sensors.',
                  time: 'Just Now',
                  isCritical: true,
                  icon: Icons.report_problem_rounded,
                  actionLabel: 'Mark Status Safe & Clear Flag',
                  onAction: _dismissAlert,
                ),
                const SizedBox(height: 20),
              ],

              // 2. Standard Historical Baseline Alerts (From your design layouts)
              _buildFigmaNotificationCard(
                title: 'Low Oxygen Saturation Warning Logged',
                subtitle: 'Vitals tracking monitored a brief drop down to 94% SpO2 blood levels at rest.',
                time: '11:42 AM',
                isCritical: false,
                icon: Icons.bloodtype_rounded,
                actionLabel: 'Review Trends Log',
                onAction: () => setState(() => _selectedTrendTab = 1),
              ),
              const SizedBox(height: 20),

              _buildFigmaNotificationCard(
                title: 'Hardware Synchronization Interrupted',
                subtitle: 'The BLE mesh loop experienced connection handshake timeout flags during streaming cycles.',
                time: 'Yesterday',
                isCritical: false,
                icon: Icons.bluetooth_disabled_rounded,
                actionLabel: 'View Device Health Diagnostics',
                onAction: () => setState(() => _currentIndex = 3),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Pixel-Perfect Reusable Figma Style Notification Component Widget
  Widget _buildFigmaNotificationCard({
    required String title,
    required String subtitle,
    required String time,
    required bool isCritical,
    required IconData icon,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final Color primaryThemeColor = isCritical ? const Color(0xFFFF5B5B) : const Color(0xFF8A3FFC);
    final Color backgroundThemeColor = isCritical ? const Color(0xFFFFEBEB) : Colors.white;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: backgroundThemeColor,
        borderRadius: BorderRadius.circular(20),
        border: isCritical ? Border.all(color: const Color(0xFFFFCDCD), width: 1.5) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isCritical ? 0.02 : 0.01),
            blurRadius: 12,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon block container
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCritical ? const Color(0xFFFFCDCD).withValues(alpha: 0.4) : const Color(0xFFF0EDFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: primaryThemeColor, size: 24),
              ),
              const SizedBox(width: 16),

              // Text Content Frame Block
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isCritical ? const Color(0xFF800000) : const Color(0xFF1E1B4B),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Color(0xFF6E6A9A), fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),

              // Timestamp layout alignment element
              Text(
                time,
                style: const TextStyle(color: Color(0xFF8B85B2), fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Divider line styling matching your layout structures
          Container(
            width: double.infinity,
            height: 1,
            color: isCritical ? const Color(0xFFFFCDCD).withValues(alpha: 0.6) : const Color(0xFFE8E5FF),
          ),
          const SizedBox(height: 16),

          // Card Action Buttons
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onAction,
              icon: Icon(Icons.arrow_right_alt_rounded, color: primaryThemeColor, size: 18),
              label: Text(
                actionLabel,
                style: TextStyle(color: primaryThemeColor, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          )
        ],
      ),
    );
  }

  // --- TAB 4: HARDWARE DEVICE HEALTH VIEW (FIGMA SCREEN 6&7) ---
  int _batteryPercent = 88;
  bool _isSyncing = false;

  Widget _buildDeviceHealthTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Device Health & Status',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B)),
          ),
          const SizedBox(height: 4),
          const Text(
            'Monitor wearable hardware diagnostics and connectivity state',
            style: TextStyle(color: Color(0xFF6E6A9A), fontSize: 14),
          ),
          const SizedBox(height: 28),

          // Side-by-side Layout Grid for Battery and Signal
          LayoutBuilder(
            builder: (context, constraints) {
              double cardWidth = (constraints.maxWidth - 24) / 2;
              if (constraints.maxWidth < 650) cardWidth = constraints.maxWidth;

              final hardwareCards = [
                // Battery Metric Box
                _buildDiagnosticCard(
                    'Hardware Power',
                    '$_batteryPercent%',
                    Icons.battery_charging_full_rounded,
                    Colors.blueAccent,
                    _batteryPercent > 20 ? 'Battery level is good' : 'Low power warning!'
                ),
                // Signal Quality Box
                _buildDiagnosticCard(
                    'Signal Strength',
                    'Excellent',
                    Icons.bluetooth_connected_rounded,
                    const Color(0xFF00D284),
                    'Connected via BLE Loop'
                ),
              ];

              return constraints.maxWidth < 650
                  ? Column(children: hardwareCards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 20), child: c)).toList())
                  : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: hardwareCards.map((c) => SizedBox(width: cardWidth, child: c)).toList());
            },
          ),
          const SizedBox(height: 28),

          // Figma Action Panel for Controls & Re-syncing
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.01), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hardware Integration Panel',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B), fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'Manually force a diagnostic state sync sequence between your ESP32 board and the live Firebase cloud streaming endpoints.',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 24),

                // Re-sync Button Interaction Layer
                SizedBox(
                  height: 48,
                  width: 200,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8A3FFC),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    onPressed: _isSyncing ? null : () async {
                      setState(() => _isSyncing = true);
                      // Simulating a minor data flash callback loop
                      await Future.delayed(const Duration(seconds: 2));
                      setState(() {
                        _isSyncing = false;
                        _batteryPercent = 91; // Boost slightly to verify changes live
                      });
                    },
                    icon: _isSyncing
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.sync_rounded, size: 18),
                    label: Text(_isSyncing ? 'Synchronizing...' : 'Sync Device State', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDiagnosticCard(String title, String status, IconData icon, Color accentColor, String footer) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.01), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Color(0xFF8B85B2), fontWeight: FontWeight.w600, fontSize: 14)),
              Icon(icon, color: accentColor, size: 24),
            ],
          ),
          const SizedBox(height: 16),
          Text(status, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
          const SizedBox(height: 12),
          Text(footer, style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
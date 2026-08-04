import 'dart:async';
import 'dart:ui';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'profile_screen.dart';
import 'profile_service.dart';
import 'vitals_service.dart';
import 'notification_service.dart';
import 'background_service.dart';
import 'app_theme.dart';
import 'audit_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final VitalsService _vitalsService = VitalsService();
  final NotificationService _notificationService = NotificationService();
  final ProfileService _profileService = ProfileService();
  bool _contactingPatient = false;

  StreamSubscription<CurrentVitals>? _vitalsSub;
  StreamSubscription<VitalThresholds>? _thresholdsSub;
  VitalThresholds _thresholds = VitalThresholds();
  bool _hrAlertActive = false;
  bool _spo2AlertActive = false;
  CurrentVitals _vitals = CurrentVitals();
  String _lastUpdatedTime = '--:--:--';
  bool _resettingAlert = false;
  bool _fallDialogShown = false;

  @override
  void initState() {
    super.initState();

    _thresholdsSub = _vitalsService.thresholdsStream().listen((thresholds) {
      if (!mounted) return;
      _thresholds = thresholds;
    });

    _vitalsSub = _vitalsService.vitalsStream().listen((vitals) {
      if (!mounted) return;
      final wasDanger = _vitals.isDanger;
      setState(() {
        _vitals = vitals;
        if (vitals.lastUpdated != null) {
          _lastUpdatedTime = _formatTime(vitals.lastUpdated!);
        }
      });

      if (vitals.isDanger && !wasDanger && !_fallDialogShown) {
        // A new fall event just started — show the countdown. Guarded by
        // _fallDialogShown so it only fires once per danger episode, not
        // on every subsequent vitals update while still in Danger state.
        _fallDialogShown = true;
        _showFallCountdownDialog();
        _showFallSystemNotification();
      } else if (!vitals.isDanger) {
        // Status cleared (either by the user or externally) — allow the
        // dialog to trigger again if a new fall happens later.
        _fallDialogShown = false;
      }

      _checkThresholdBreach(vitals);
    });

    _notificationService.initialize(
      onForegroundMessage: (RemoteMessage message) {
        if (!mounted) return;
        final title = message.notification?.title ?? 'MediWrist Alert';
        final body = message.notification?.body ?? '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(body.isEmpty ? title : '$title — $body'),
            backgroundColor: Colors.redAccent,
          ),
        );
      },
    );

    // Keeps fall detection alive when the app is backgrounded, by
    // running an independent listener inside a persistent Android
    // foreground service — otherwise Android's Doze battery-saving
    // mode can delay or suspend the in-app listener above.
    initializeBackgroundService().then((_) {
      return startMonitoringService();
    }).then((_) {
      debugPrint('MediWrist: background monitoring service started successfully');
    }).catchError((e, stack) {
      debugPrint('MediWrist: background service failed to start: $e');
      debugPrint('$stack');
    });
  }

  @override
  void dispose() {
    _vitalsSub?.cancel();
    _thresholdsSub?.cancel();
    super.dispose();
  }

  String _formatTime(int ms) {
    final now = DateTime.fromMillisecondsSinceEpoch(ms);
    String period = now.hour >= 12 ? 'PM' : 'AM';
    int hour12 = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    return "${hour12.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} $period";
  }

  void _checkThresholdBreach(CurrentVitals vitals) {
    if (vitals.heartRate == 0 && vitals.spo2 == 0) {
      // No real reading yet (e.g. before hardware/test data exists) —
      // avoid flagging the default zero values as abnormal.
      return;
    }

    final hrAbnormal = vitals.heartRate < _thresholds.minHeartRate || vitals.heartRate > _thresholds.maxHeartRate;
    if (hrAbnormal && !_hrAlertActive) {
      _hrAlertActive = true;
      _vitalsService.pushThresholdAlert(
        title: 'Abnormal Heart Rate Detected',
        message: 'Heart rate reading of ${vitals.heartRate} BPM is outside the configured safe range (${_thresholds.minHeartRate}-${_thresholds.maxHeartRate} BPM).',
      );
    } else if (!hrAbnormal) {
      _hrAlertActive = false;
    }

    final spo2Abnormal = vitals.spo2 < _thresholds.minSpo2;
    if (spo2Abnormal && !_spo2AlertActive) {
      _spo2AlertActive = true;
      _vitalsService.pushThresholdAlert(
        title: 'Low Blood Oxygen Detected',
        message: 'SpO2 reading of ${vitals.spo2}% is below the configured safe minimum (${_thresholds.minSpo2}%).',
      );
    } else if (!spo2Abnormal) {
      _spo2AlertActive = false;
    }
  }

  Future<void> _showFallSystemNotification() async {
    try {
      final profile = await _profileService.fetchProfile();
      final uid = _vitalsService.uid;
      if (uid == null) return;
      await _notificationService.showFallAlertNotification(
        uid: uid,
        patientName: profile.name.isEmpty ? 'Patient' : profile.name,
        patientNumber: profile.contactNumber.trim(),
      );
    } catch (e) {
      debugPrint('Failed to show fall notification: $e');
    }
  }

  Future<void> _showFallCountdownDialog() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: _FallCountdownDialog(
            seconds: 30,
            onExpire: () async {
              // No response in time — place the call automatically,
              // without requiring anyone to tap anything.
              await AuditService().logEvent(
                type: 'ALERT',
                message: 'Auto-call triggered: no response to fall alert within 30s — calling patient',
              );
              await _contactPatient();
            },
            onCancel: () async {
              // User confirmed they're OK — clear the alert back to Safe.
              await _dismissAlert();
            },
            onCallNow: () async {
              await _contactPatient();
            },
          ),
        );
      },
    );
  }

  Future<void> _contactPatient() async {
    setState(() => _contactingPatient = true);
    try {
      final profile = await _profileService.fetchProfile();
      // The caregiver calls the patient's own number directly — this is
      // NOT a separate third-party emergency contact. This app is used
      // by a caregiver monitoring a patient wearing the wristband, so
      // reaching the patient's own phone is the primary response.
      final number = profile.contactNumber.trim();

      if (number.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No patient contact number saved. Add one in Profile first.'),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        return;
      }

      // True zero-tap auto-dial is only possible on Android, and only
      // with the CALL_PHONE permission explicitly granted. iOS never
      // allows this under any circumstance — Apple restricts it
      // platform-wide, so tel: (dialer-open, requires a manual tap)
      // is the ceiling there.
      if (!kIsWeb && Platform.isAndroid) {
        final status = await Permission.phone.request();
        if (status.isGranted) {
          final placed = await FlutterPhoneDirectCaller.callNumber(number);
          if (placed == true) {
            return; // call placed directly, no dialer tap needed
          }
        }
        // Permission denied, or the direct-call plugin failed — fall
        // through to the dialer-open fallback below so the user still
        // has a manual path.
        if (mounted && !status.isGranted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Call permission denied — opening dialer instead. Enable Phone permission in Settings for automatic calling.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }

      final uri = Uri(scheme: 'tel', path: number);
      final launched = await launchUrl(uri);

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open dialer for $number'), backgroundColor: Colors.redAccent),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to contact patient: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _contactingPatient = false);
    }
  }

  Future<void> _dismissAlert() async {
    setState(() => _resettingAlert = true);
    try {
      await _vitalsService.resetFallAlert();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reset alert: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _resettingAlert = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? "nukman.muslim@student.gmi.edu.my";

    final List<Widget> pages = [
      _buildLiveMonitorTab(),
      _buildTrendsTab(),
      _buildAlertsTab(),
      _buildDeviceHealthTab(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          // Fresher gradient — lighter and airier at the top instead of
          // flat lavender throughout, so the screen doesn't feel dense.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFF7F5FF), // near-white violet at the top — air
                  Color(0xFFEDEAFF),
                  Color(0xFFDDD7FF), // richer violet mist lower down
                ],
                stops: [0.0, 0.45, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          // Soft ambient light blobs — the same glass/blur treatment the
          // Admin Dashboard already uses, brought over here so both
          // sides of the app share one visual language instead of
          // feeling like two different products.
          Positioned(
            top: -80,
            right: -60,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.violet.withValues(alpha: 0.16),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: -90,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // A cool mint accent — the one deliberate "fresh" note
                  // against the violet identity, kept faint enough to
                  // read as ambient light rather than a shape.
                  color: const Color(0xFF4FD1C5).withValues(alpha: 0.10),
                ),
              ),
            ),
          ),

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  color: Colors.white.withValues(alpha: 0.6),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        child: const Icon(Icons.blur_circular, color: Color(0xFF8A3FFC)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              userEmail,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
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
                      ),
                      const SizedBox(width: 12),
                      TextButton.icon(
                        onPressed: () {
                          stopMonitoringService();
                          FirebaseAuth.instance.signOut();
                        },
                        icon: const Icon(Icons.logout, size: 16, color: Color(0xFF8A3FFC)),
                        label: const Text('Logout', style: TextStyle(color: Color(0xFF8A3FFC), fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                ),
                Expanded(child: pages[_currentIndex]),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: EdgeInsets.zero,
        child: _FloatingNavBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            _NavItem(Icons.insights_rounded, 'Monitor'),
            _NavItem(Icons.trending_up_rounded, 'Trends'),
            _NavItem(Icons.notifications_active_outlined, 'Alerts'),
            _NavItem(Icons.developer_board, 'Device'),
            _NavItem(Icons.person_outline_rounded, 'Profile'),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: LIVE MONITOR SCREEN (real Firebase stream) ---
  Widget _buildLiveMonitorTab() {
    final bool isDanger = _vitals.isDanger;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Live Vitals Monitor', style: AppText.theme.headlineLarge),
                  const SizedBox(height: 4),
                  Text('Real-time device data and health metrics', style: AppText.theme.bodyMedium),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: AppColors.safe, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Text('Connected to Device', style: TextStyle(color: AppColors.midnight, fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 24),
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            decoration: BoxDecoration(
              color: isDanger ? AppColors.dangerSoft : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDanger ? AppColors.danger.withValues(alpha: 0.3) : Colors.white, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: (isDanger ? AppColors.danger : AppColors.midnight).withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Device Status', style: TextStyle(color: isDanger ? AppColors.danger : AppColors.safe, fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
                        const SizedBox(height: 6),
                        Text(
                          isDanger ? '⚠️ Fall Warning Triggered' : 'All Clear',
                          style: GoogleFonts.sora(fontSize: 21, fontWeight: FontWeight.w700, color: isDanger ? const Color(0xFFB91C1C) : const Color(0xFF00734F)),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time_rounded, color: isDanger ? AppColors.danger : AppColors.safe, size: 15),
                        const SizedBox(width: 6),
                        Text('Updated $_lastUpdatedTime', style: TextStyle(color: isDanger ? AppColors.danger : AppColors.safe, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
                if (isDanger) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [AppColors.danger, Color(0xFFDC2626)]),
                        boxShadow: [BoxShadow(color: AppColors.danger.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _contactingPatient ? null : _contactPatient,
                          child: Center(
                            child: _contactingPatient
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.call_rounded, size: 18, color: Colors.white),
                                const SizedBox(width: 8),
                                Text('Contact Patient', style: GoogleFonts.sora(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              double cardWidth = (constraints.maxWidth - 48) / 3;
              if (constraints.maxWidth < 800) cardWidth = constraints.maxWidth;

              final cards = [
                _buildFigmaCard('Heart Rate', '${_vitals.heartRate}', 'BPM', 'Normal range', AppColors.danger, const Color(0xFFFFEBEB), Icons.favorite_rounded),
                _buildFigmaCard('Blood Oxygen', '${_vitals.spo2}', '%', 'Optimal level', AppColors.violet, AppColors.violetSoft, Icons.waves_rounded),
                _buildFigmaCard('Motion Status', _vitals.motionStatus, '', isDanger ? 'Fall alert' : 'No fall detected', AppColors.safe, const Color(0xFFE2F9EE), Icons.bolt_rounded),
              ];

              return constraints.maxWidth < 800
                  ? Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 16), child: c)).toList())
                  : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: cards.map((c) => SizedBox(width: cardWidth, child: c)).toList());
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFigmaCard(String title, String mainValue, String unit, String bottomLabel, Color accentColor, Color iconBg, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(color: AppColors.slateLight, fontWeight: FontWeight.w600, fontSize: 13.5)),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: accentColor, size: 20),
              )
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(text: mainValue, style: AppText.vitalNumber()),
                if (unit.isNotEmpty) ...[
                  const TextSpan(text: ' '),
                  TextSpan(text: unit, style: TextStyle(fontSize: 14, color: AppColors.slateLight, fontWeight: FontWeight.w500)),
                ]
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            height: 4,
            decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(10)),
          ),
          const SizedBox(height: 10),
          Text(bottomLabel, style: TextStyle(color: AppColors.slateLight, fontSize: 12.5, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // --- TAB 2: TRENDS SCREEN (real historical data) ---
  int _selectedTrendTab = 0; // 0 for Heart Rate, 1 for SpO2

  Widget _buildTrendsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Vitals Trends', style: AppText.theme.headlineLarge),
          const SizedBox(height: 4),
          Text('Review historical metrics and pattern tracking data logs', style: AppText.theme.bodyMedium),
          const SizedBox(height: 24),
          _buildTrendSegmentedControl(),
          const SizedBox(height: 24),
          StreamBuilder<List<VitalsHistoryPoint>>(
            stream: _vitalsService.historyStream(),
            builder: (context, snapshot) {
              final points = snapshot.data ?? [];

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 8))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedTrendTab == 0 ? 'Heart Rate Pattern' : 'Blood Oxygen Stability Tracking',
                      style: AppText.theme.titleLarge,
                    ),
                    const SizedBox(height: 28),
                    if (points.isEmpty)
                      SizedBox(
                        height: 220,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(color: AppColors.violetSoft, shape: BoxShape.circle),
                                child: Icon(Icons.show_chart_rounded, color: AppColors.violet.withValues(alpha: 0.6), size: 32),
                              ),
                              const SizedBox(height: 16),
                              Text('No historical data yet', style: TextStyle(color: AppColors.midnight, fontWeight: FontWeight.w600, fontSize: 14)),
                              const SizedBox(height: 4),
                              Text(
                                'Trends will appear once your MediWrist device\nstarts sending readings.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.slateLight, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 300,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 16.0, left: 0.0),
                          child: LineChart(_getChartData(points)),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Sliding pill segmented control — fixes the previous overflow (the
  /// old two-button Row had no Flexible around the label text, so
  /// "Oxygen Level" didn't fit on narrower screens) and reads as a
  /// single deliberate control rather than two separate buttons.
  Widget _buildTrendSegmentedControl() {
    final segments = [
      (label: 'Heart Rate', icon: Icons.favorite_rounded, color: AppColors.danger),
      (label: 'Oxygen', icon: Icons.waves_rounded, color: AppColors.violet),
    ];

    return Container(
      width: double.infinity,
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / segments.length;
          return Stack(
            alignment: Alignment.center,
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                left: slotWidth * _selectedTrendTab,
                width: slotWidth,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: segments[_selectedTrendTab].color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              Row(
                children: List.generate(segments.length, (index) {
                  final segment = segments[index];
                  final isSelected = index == _selectedTrendTab;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => setState(() => _selectedTrendTab = index),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(segment.icon, color: isSelected ? Colors.white : AppColors.slateLight, size: 17),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              segment.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: isSelected ? Colors.white : AppColors.midnight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  LineChartData _getChartData(List<VitalsHistoryPoint> points) {
    final color = _selectedTrendTab == 0 ? const Color(0xFFFF5B5B) : const Color(0xFF8A3FFC);
    final spots = points.asMap().entries.map((e) {
      final value = _selectedTrendTab == 0 ? e.value.heartRate : e.value.spo2;
      return FlSpot(e.key.toDouble(), value.toDouble());
    }).toList();

    return LineChartData(
      gridData: const FlGridData(show: true, drawVerticalLine: false),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (value, meta) {
              final i = value.toInt();
              if (i < 0 || i >= points.length) return const Text('');
              return Text(_formatTime(points[i].timestamp).replaceAll(RegExp(r':\d{2} '), ' '),
                  style: const TextStyle(color: Color(0xFF8B85B2), fontSize: 10));
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: color,
          barWidth: 4,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(show: true, color: color.withValues(alpha: 0.1)),
        ),
      ],
    );
  }

  // --- TAB 3: ALERTS LOG VIEW (real Firebase alerts + live fall card) ---
  Widget _buildAlertsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('System Notifications', style: AppText.theme.headlineLarge),
          const SizedBox(height: 4),
          Text('Track critical hardware emergency warnings and vital threshold flags', style: AppText.theme.bodyMedium),
          const SizedBox(height: 24),
          if (_vitals.isDanger) ...[
            _buildFigmaNotificationCard(
              title: 'Fall Detection Emergency Alert Triggered',
              subtitle: 'A high-impact motion profile has been registered by your wristband device accelerometer sensors.',
              time: 'Just Now',
              severity: 'critical',
              resolved: false,
              icon: Icons.report_problem_rounded,
              actionLabel: _resettingAlert ? 'Clearing...' : 'Mark Status Safe & Clear Flag',
              onAction: _resettingAlert ? () {} : _dismissAlert,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(colors: [AppColors.danger, Color(0xFFDC2626)]),
                  boxShadow: [BoxShadow(color: AppColors.danger.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _contactingPatient ? null : _contactPatient,
                    child: Center(
                      child: _contactingPatient
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.call_rounded, size: 18, color: Colors.white),
                          const SizedBox(width: 8),
                          Text('Contact Patient', style: GoogleFonts.sora(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
          StreamBuilder<List<AlertEntry>>(
            stream: _vitalsService.alertsStream(),
            builder: (context, snapshot) {
              final alerts = snapshot.data ?? [];

              if (alerts.isEmpty && !_vitals.isDanger) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 8))],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(color: AppColors.violetSoft, shape: BoxShape.circle),
                        child: Icon(Icons.notifications_off_outlined, color: AppColors.violet.withValues(alpha: 0.6), size: 32),
                      ),
                      const SizedBox(height: 16),
                      Text('No alerts yet', style: TextStyle(color: AppColors.midnight, fontWeight: FontWeight.w600, fontSize: 14.5)),
                      const SizedBox(height: 4),
                      Text('You\'ll see fall alerts and threshold warnings here.', style: TextStyle(color: AppColors.slateLight, fontSize: 12.5)),
                    ],
                  ),
                );
              }

              return Column(
                children: alerts.map((alert) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildFigmaNotificationCard(
                      title: alert.title,
                      subtitle: alert.message,
                      time: _formatTime(alert.timestamp),
                      severity: alert.type,
                      resolved: alert.resolved,
                      icon: alert.type == 'critical'
                          ? Icons.report_problem_rounded
                          : alert.type == 'warning'
                          ? Icons.bloodtype_rounded
                          : Icons.info_outline_rounded,
                      actionLabel: alert.resolved ? 'Resolved' : 'Acknowledge',
                      onAction: alert.resolved ? () {} : () => _vitalsService.resolveAlert(alert.id),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFigmaNotificationCard({
    required String title,
    required String subtitle,
    required String time,
    required String severity, // 'critical' | 'warning' | 'info'
    required bool resolved,
    required IconData icon,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    // Once acknowledged, fade everything to a calm neutral — the point
    // of color-coding is to draw the eye to what still needs attention,
    // not to keep shouting at things already handled.
    late final Color primaryThemeColor;
    late final Color backgroundThemeColor;
    late final Color borderThemeColor;
    late final Color titleColor;

    if (resolved) {
      primaryThemeColor = AppColors.slateLight;
      backgroundThemeColor = Colors.white;
      borderThemeColor = Colors.transparent;
      titleColor = AppColors.slate;
    } else {
      switch (severity) {
        case 'critical':
          primaryThemeColor = AppColors.danger;
          backgroundThemeColor = AppColors.dangerSoft;
          borderThemeColor = AppColors.danger.withValues(alpha: 0.25);
          titleColor = const Color(0xFF800000);
          break;
        case 'warning':
          primaryThemeColor = const Color(0xFFB45309); // amber-800
          backgroundThemeColor = const Color(0xFFFEF3C7); // amber-100
          borderThemeColor = const Color(0xFFF59E0B).withValues(alpha: 0.3); // amber-500
          titleColor = const Color(0xFF92400E); // amber-900
          break;
        default:
          primaryThemeColor = AppColors.violet;
          backgroundThemeColor = Colors.white;
          borderThemeColor = Colors.transparent;
          titleColor = AppColors.midnight;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: backgroundThemeColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderThemeColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: (resolved ? AppColors.midnight : primaryThemeColor).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: resolved ? AppColors.violetSoft : Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: primaryThemeColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: titleColor),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(color: AppColors.slate, fontSize: 12.5, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(time, style: TextStyle(color: AppColors.slateLight, fontSize: 11.5, fontWeight: FontWeight.w600)),
              const SizedBox(width: 8),
              Flexible(
                child: TextButton.icon(
                  onPressed: onAction,
                  icon: Icon(Icons.arrow_right_alt_rounded, color: primaryThemeColor, size: 17),
                  label: Text(
                    actionLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: primaryThemeColor, fontWeight: FontWeight.w700, fontSize: 12.5),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- TAB 4: HARDWARE DEVICE HEALTH VIEW (real Firebase stream) ---
  bool _isSyncing = false;

  Widget _buildDeviceHealthTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Device Health & Status', style: AppText.theme.headlineLarge),
          const SizedBox(height: 4),
          Text('Monitor wearable hardware diagnostics and connectivity state', style: AppText.theme.bodyMedium),
          const SizedBox(height: 24),
          StreamBuilder<DeviceHealth>(
            stream: _vitalsService.deviceHealthStream(),
            builder: (context, snapshot) {
              final device = snapshot.data ?? DeviceHealth();

              if (!device.hasData) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(36),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 8))],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(color: AppColors.violetSoft, shape: BoxShape.circle),
                        child: Icon(Icons.watch_outlined, color: AppColors.violet.withValues(alpha: 0.6), size: 32),
                      ),
                      const SizedBox(height: 16),
                      Text('Waiting for device connection', style: TextStyle(color: AppColors.midnight, fontWeight: FontWeight.w600, fontSize: 14.5)),
                      const SizedBox(height: 4),
                      Text(
                        'Diagnostics will appear once your MediWrist wristband connects.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.slateLight, fontSize: 12.5),
                      ),
                    ],
                  ),
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  double cardWidth = (constraints.maxWidth - 16) / 2;
                  if (constraints.maxWidth < 650) cardWidth = constraints.maxWidth;

                  final battery = device.batteryPercent ?? 0;
                  final hardwareCards = [
                    _buildDiagnosticCard(
                        'Hardware Power',
                        '$battery%',
                        Icons.battery_charging_full_rounded,
                        const Color(0xFF3B82F6),
                        battery > 20 ? 'Battery level is good' : 'Low power warning!'
                    ),
                    _buildDiagnosticCard(
                        'Signal Strength',
                        device.signalStrength ?? 'Unknown',
                        Icons.bluetooth_connected_rounded,
                        device.connected ? AppColors.safe : AppColors.slateLight,
                        device.connected ? 'Connected via BLE Loop' : 'Not connected'
                    ),
                  ];

                  return constraints.maxWidth < 650
                      ? Column(children: hardwareCards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 16), child: c)).toList())
                      : Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: hardwareCards.map((c) => SizedBox(width: cardWidth, child: c)).toList());
                },
              );
            },
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hardware Integration Panel', style: AppText.theme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Manually request a diagnostic state sync between your ESP32 board and the live Firebase cloud streaming endpoints.',
                  style: TextStyle(color: AppColors.slate, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: const LinearGradient(colors: [AppColors.violet, Color(0xFF6D28D9)]),
                      boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: _isSyncing ? null : () async {
                          setState(() => _isSyncing = true);
                          try {
                            await _vitalsService.requestDeviceSync();
                          } finally {
                            if (mounted) setState(() => _isSyncing = false);
                          }
                        },
                        child: Center(
                          child: _isSyncing
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.sync_rounded, size: 18, color: Colors.white),
                              const SizedBox(width: 8),
                              Text('Request Device Sync', style: GoogleFonts.sora(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14)),
                            ],
                          ),
                        ),
                      ),
                    ),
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
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: AppColors.midnight.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.slateLight, fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: accentColor, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            status,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.sora(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.midnight),
          ),
          const SizedBox(height: 10),
          Text(footer, style: TextStyle(color: AppColors.slateLight, fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

/// Non-dismissible countdown shown the instant a fall is detected.
/// If nobody cancels it within [seconds], onExpire() fires automatically
/// — this is what makes emergency calling work even if the wristband
/// wearer is unconscious and can't tap anything themselves.
class _FallCountdownDialog extends StatefulWidget {
  final int seconds;
  final Future<void> Function() onExpire;
  final Future<void> Function() onCancel;
  final Future<void> Function() onCallNow;

  const _FallCountdownDialog({
    required this.seconds,
    required this.onExpire,
    required this.onCancel,
    required this.onCallNow,
  });

  @override
  State<_FallCountdownDialog> createState() => _FallCountdownDialogState();
}

class _FallCountdownDialogState extends State<_FallCountdownDialog> {
  late int _secondsLeft;
  Timer? _timer;
  bool _resolving = false;

  @override
  void initState() {
    super.initState();
    _secondsLeft = widget.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        _finish(widget.onExpire);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _finish(Future<void> Function() action) async {
    if (_resolving) return;
    _resolving = true;
    _timer?.cancel();
    await action();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      title: Row(
        children: const [
          Icon(Icons.report_problem_rounded, color: Colors.redAccent, size: 28),
          SizedBox(width: 10),
          Text('Fall Detected', style: TextStyle(color: Color(0xFF800000), fontWeight: FontWeight.bold)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Contacting the patient automatically in',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[700], fontSize: 14),
          ),
          const SizedBox(height: 12),
          Text(
            '$_secondsLeft',
            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.redAccent),
          ),
          const Text('seconds', style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 16),
          const Text(
            'If this was a false alarm, tap "I\'m OK" to cancel.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF6E6A9A), fontSize: 12),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => _finish(widget.onCancel),
          child: const Text("I'm OK — Cancel", style: TextStyle(color: Color(0xFF00B074), fontWeight: FontWeight.bold)),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: () => _finish(widget.onCallNow),
          icon: const Icon(Icons.call_rounded, size: 16, color: Colors.white),
          label: const Text('Call Now', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem(this.icon, this.label);
}

/// The nav bar's signature look: a floating rounded pill, lifted off
/// the screen edge, with a soft violet indicator that slides behind
/// the active icon instead of just swapping color instantly.
class _FloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<_NavItem> items;

  const _FloatingNavBar({
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.midnight.withValues(alpha: 0.10),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotWidth = constraints.maxWidth / items.length;
            return Stack(
              alignment: Alignment.center,
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: slotWidth * currentIndex + 8,
                  top: 8,
                  width: slotWidth - 16,
                  height: 48,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.violetSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                Row(
                  children: List.generate(items.length, (index) {
                    final item = items[index];
                    final isSelected = index == currentIndex;
                    return Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => onTap(index),
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontSize: isSelected ? 10.5 : 0,
                            height: isSelected ? 1.2 : 0.01,
                            fontWeight: FontWeight.w600,
                            color: AppColors.violet,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedScale(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOutBack,
                                scale: isSelected ? 1.08 : 1.0,
                                child: Icon(
                                  item.icon,
                                  size: 22,
                                  color: isSelected ? AppColors.violet : AppColors.slateLight,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(item.label, maxLines: 1, overflow: TextOverflow.clip),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
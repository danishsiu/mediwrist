import 'dart:async';
import 'dart:ui';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'lantern_button.dart';
import 'audit_service.dart';
import 'floating_nav_bar.dart';
import 'theme_controller.dart';
import 'theme_palette.dart';
import 'glass_card.dart';
import 'mediwrist_logo.dart';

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
  bool _themeLoaded = false;

  /// The selected appearance is owned by MyApp (above MaterialApp), so the
  /// whole app — Material's own defaults included — stays in one mode.
  AppPalette get _palette => AppThemeScope.of(context).palette;

  /// Titles shown in the shared header, indexed by tab. Kept next to the
  /// nav items below so a new tab can't be added without naming it.
  static const List<String> _pageTitles = [
    'Live Vitals',
    'Vitals Trends',
    'Notifications',
    'Device Health',
    'Profile',
  ];

  /// Shared scroll padding for every tab. The bottom value clears the
  /// floating nav bar so the last card isn't tucked under it.
  static const EdgeInsets _tabPadding = EdgeInsets.fromLTRB(20, 20, 20, 28);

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
            backgroundColor: AppColors.danger,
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Runs here rather than in initState because reading the theme scope
    // requires an inherited-widget lookup. Guarded so the patient's stored
    // choice can't overwrite a selection they make later in the session.
    if (!_themeLoaded) {
      _themeLoaded = true;
      _loadThemePreference(AppThemeScope.of(context));
    }
  }

  /// Loads the patient's saved appearance once at startup. If this fails
  /// (e.g. offline), the app just keeps the default Violet Bloom theme —
  /// same as the app's behavior before theming existed.
  Future<void> _loadThemePreference(ThemeController controller) async {
    try {
      final settings = await _profileService.fetchSettings();
      if (mounted) {
        controller.applyStored(
          themeId: settings.themeMode,
          brightnessId: settings.brightnessMode,
        );
      }
    } catch (e) {
      debugPrint('MediWrist: failed to load theme preference: $e');
    }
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
    final palette = _palette;
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: _FallCountdownDialog(
            palette: palette,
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
              backgroundColor: AppColors.danger,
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
              backgroundColor: AppColors.warning,
            ),
          );
        }
      }

      final uri = Uri(scheme: 'tel', path: number);
      final launched = await launchUrl(uri);

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open dialer for $number'), backgroundColor: AppColors.danger),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to contact patient: $e'), backgroundColor: AppColors.danger),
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
          SnackBar(content: Text('Failed to reset alert: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _resettingAlert = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;

    // The status bar sits directly on the app's own gradient, so its
    // icons have to invert with the theme or they vanish into it.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: palette.isDark
          ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent)
          : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
      body: Stack(
        children: [
          // Theme-driven gradient — lighter and airier at the top instead
          // of flat throughout, so the screen doesn't feel dense.
          Container(
            decoration: BoxDecoration(gradient: palette.backgroundGradient),
          ),

          // Soft ambient light blobs, light mode only. Over a dark ground
          // these stop being an ambient wash and become glowing orbs —
          // the decorative tell that makes a dark theme look generic
          // rather than clinical.
          if (palette.usesAmbientGlow) ...[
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
                    color: palette.blobPrimary,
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
                    color: palette.blobSecondary,
                  ),
                ),
              ),
            ),
          ],

          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // One header per screen instead of two. It names the tab
                // you're on (each tab used to repeat that as a heading in
                // its own scroll body, below a bar showing an email address
                // that wasn't actionable), so content starts higher up and
                // you always know where you are.
                _maybeBlur(
                  palette: palette,
                  sigma: 16,
                  child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 8, 8, 10),
                      color: palette.glassSurface,
                      child: Row(
                        children: [
                          // The brand mark doubles as a shortcut to Profile —
                          // the tab furthest from the thumb on a 5-tab bar.
                          Tooltip(
                            message: 'Go to Profile',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () => setState(() => _currentIndex = 4),
                              child: const SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(child: MediWristMark(size: 26)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _pageTitles[_currentIndex],
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                  style: GoogleFonts.sora(
                                    fontWeight: FontWeight.w700,
                                    color: palette.foreground,
                                    fontSize: 17,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Log out',
                            onPressed: () {
                              stopMonitoringService();
                              FirebaseAuth.instance.signOut();
                            },
                            icon: Icon(Icons.logout_rounded, size: 20, color: palette.primary),
                          ),
                        ],
                      ),
                    ),
                ),
                // A short cross-fade (with a few pixels of lift) makes a
                // tab change read as a move between places rather than a
                // jump cut. Keyed so AnimatedSwitcher can tell tabs apart.
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.02),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey<int>(_currentIndex),
                      child: _buildTab(_currentIndex),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: EdgeInsets.zero,
        child: FloatingNavBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          palette: palette,
          // Surfaces an in-progress fall alert on the Alerts tab from
          // anywhere in the app.
          attentionIndexes: _vitals.isDanger ? const {2} : const {},
          items: const [
            NavItem(Icons.monitor_heart_rounded, 'Monitor'),
            NavItem(Icons.trending_up_rounded, 'Trends'),
            NavItem(Icons.notifications_active_outlined, 'Alerts'),
            NavItem(Icons.watch_rounded, 'Device'),
            NavItem(Icons.person_rounded, 'Profile'),
          ],
        ),
      ),
      ),
    );
  }

  /// Applies a backdrop blur only when the theme actually uses translucent
  /// surfaces. Dark mode's surfaces are opaque, so the filter would buy an
  /// offscreen render pass per card and show nothing for it.
  Widget _maybeBlur({
    required AppPalette palette,
    required double sigma,
    required Widget child,
    BorderRadius? radius,
  }) {
    if (!palette.usesBlur) {
      return radius == null ? ClipRect(child: child) : ClipRRect(borderRadius: radius, child: child);
    }
    final blurred = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: child,
    );
    return radius == null ? ClipRect(child: blurred) : ClipRRect(borderRadius: radius, child: blurred);
  }

  /// Builds only the visible tab. The previous version built all five on
  /// every rebuild, and the live vitals stream rebuilds this screen often.
  Widget _buildTab(int index) {
    switch (index) {
      case 0:
        return _buildLiveMonitorTab();
      case 1:
        return _buildTrendsTab();
      case 2:
        return _buildAlertsTab();
      case 3:
        return _buildDeviceHealthTab();
      default:
        return const ProfileScreen();
    }
  }

  // --- TAB 1: LIVE MONITOR SCREEN (real Firebase stream) ---
  Widget _buildLiveMonitorTab() {
    final bool isDanger = _vitals.isDanger;
    final palette = _palette;

    return SingleChildScrollView(
      padding: _tabPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sized to its content rather than stretched edge-to-edge — a
          // full-width bar would read as a section, not a status chip.
          Align(
            alignment: Alignment.centerLeft,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: palette.glassSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.glassBorder, width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: palette.safe, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text('Connected to Device', style: TextStyle(color: palette.foreground, fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _maybeBlur(
            palette: palette,
            sigma: 16,
            radius: BorderRadius.circular(24),
            child: AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
            decoration: BoxDecoration(
              color: isDanger ? palette.dangerSoft.withValues(alpha: palette.isDark ? 0.9 : 1) : palette.glassSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: isDanger ? AppColors.danger.withValues(alpha: 0.3) : palette.glassBorder, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: isDanger
                      ? AppColors.danger.withValues(alpha: palette.isDark ? 0.3 : 0.18)
                      : palette.shadow(),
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
                        Text('Device Status', style: TextStyle(color: isDanger ? AppColors.danger : palette.safe, fontSize: 12.5, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isDanger) ...[
                              Icon(Icons.report_problem_rounded, color: palette.dangerStrong, size: 20),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Text(
                                isDanger ? 'Fall Warning Triggered' : 'All Clear',
                                style: GoogleFonts.sora(fontSize: 21, fontWeight: FontWeight.w700, color: isDanger ? palette.dangerStrong : palette.safeStrong),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time_rounded, color: isDanger ? AppColors.danger : palette.safe, size: 15),
                        const SizedBox(width: 6),
                        Text('Updated $_lastUpdatedTime', style: TextStyle(color: isDanger ? AppColors.danger : palette.safe, fontSize: 12.5, fontWeight: FontWeight.w600)),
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
                        boxShadow: palette.buttonShadow(AppColors.danger),
                      ),
                      child: LanternButton(
                        borderRadius: BorderRadius.circular(14),
                        glowColor: Colors.white,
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
                ],
              ],
            ),
            ),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) {
              // Same comparisons _checkThresholdBreach uses to fire alerts — these
              // cards used to show a hardcoded "Normal range"/"Optimal level" label
              // no matter the reading, so a value already flagged abnormal on the
              // Alerts page still looked fine here.
              final hrAbnormal = _vitals.heartRate < _thresholds.minHeartRate || _vitals.heartRate > _thresholds.maxHeartRate;
              final spo2Abnormal = _vitals.spo2 < _thresholds.minSpo2;
              final heartRate = _buildFigmaCard(
                palette,
                'Heart Rate',
                '${_vitals.heartRate}',
                'BPM',
                hrAbnormal ? 'Outside safe range' : 'Normal range',
                hrAbnormal ? AppColors.danger : palette.safe,
                Icons.favorite_rounded,
              );
              final oxygen = _buildFigmaCard(
                palette,
                'Blood Oxygen',
                '${_vitals.spo2}',
                '%',
                spo2Abnormal ? 'Below safe minimum' : 'Optimal level',
                spo2Abnormal ? AppColors.danger : palette.primary,
                Icons.waves_rounded,
              );
              // deviceStatus (isDanger) is the authoritative fall signal — motionStatus
              // is a separate field the hardware writes and can lag behind or disagree
              // with it, which used to show "Normal" here while the banner said Danger.
              final motion = _buildFigmaCard(
                palette,
                'Motion Status',
                isDanger ? 'Fall Detected' : _vitals.motionStatus,
                '',
                isDanger ? 'Fall alert' : 'No fall detected',
                isDanger ? AppColors.danger : palette.safe,
                isDanger ? Icons.report_problem_rounded : Icons.bolt_rounded,
              );

              if (constraints.maxWidth >= 800) {
                final cardWidth = (constraints.maxWidth - 48) / 3;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [heartRate, oxygen, motion]
                      .map((c) => SizedBox(width: cardWidth, child: c))
                      .toList(),
                );
              }

              // On a phone the two numeric readings pair up side by side so
              // both are visible at a glance without scrolling, and the
              // motion status — a phrase, not a number — keeps full width.
              return Column(
                children: [
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: heartRate),
                        const SizedBox(width: 14),
                        Expanded(child: oxygen),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  motion,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /// The icon wash is derived from the accent rather than passed in, so a
  /// vitals card can't end up with a light-mode pastel tile on a dark card.
  Widget _buildFigmaCard(AppPalette palette, String title, String mainValue, String unit, String bottomLabel, Color accentColor, IconData icon) {
    return GlassCard(
      palette: palette,
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Flexible so a long label can't overflow the card when two
              // of these sit side by side on a narrow phone.
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: palette.slateLight, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: palette.iconWash(accentColor), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: accentColor, size: 18),
              )
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(text: mainValue, style: AppText.vitalNumber(color: palette.foreground, size: 32)),
                  if (unit.isNotEmpty) ...[
                    const TextSpan(text: ' '),
                    TextSpan(text: unit, style: TextStyle(fontSize: 14, color: palette.slateLight, fontWeight: FontWeight.w500)),
                  ]
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            height: 4,
            decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(10)),
          ),
          const SizedBox(height: 10),
          Text(bottomLabel, style: TextStyle(color: palette.slateLight, fontSize: 12.5, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // --- TAB 2: TRENDS SCREEN (real historical data) ---
  int _selectedTrendTab = 0; // 0 for Heart Rate, 1 for SpO2

  Widget _buildTrendsTab() {
    final palette = _palette;
    return SingleChildScrollView(
      padding: _tabPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTrendSegmentedControl(palette),
          const SizedBox(height: 20),
          StreamBuilder<List<VitalsHistoryPoint>>(
            stream: _vitalsService.historyStream(),
            builder: (context, snapshot) {
              final points = snapshot.data ?? [];

              return GlassCard(
                palette: palette,
                padding: const EdgeInsets.all(24),
                borderRadius: BorderRadius.circular(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedTrendTab == 0 ? 'Heart Rate Pattern' : 'Blood Oxygen Stability Tracking',
                      style: AppText.theme.titleLarge!.copyWith(color: palette.foreground),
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
                                decoration: BoxDecoration(color: palette.primarySoft, shape: BoxShape.circle),
                                child: Icon(Icons.show_chart_rounded, color: palette.primary.withValues(alpha: 0.6), size: 32),
                              ),
                              const SizedBox(height: 16),
                              Text('No historical data yet', style: TextStyle(color: palette.foreground, fontWeight: FontWeight.w600, fontSize: 14)),
                              const SizedBox(height: 4),
                              Text(
                                'Trends will appear once your MediWrist device\nstarts sending readings.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: palette.slateLight, fontSize: 12),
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
                          child: LineChart(_getChartData(points, palette)),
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
  Widget _buildTrendSegmentedControl(AppPalette palette) {
    final segments = [
      (label: 'Heart Rate', icon: Icons.favorite_rounded, color: AppColors.danger),
      (label: 'Oxygen', icon: Icons.waves_rounded, color: palette.primary),
    ];

    return GlassCard(
      palette: palette,
      padding: const EdgeInsets.all(4),
      borderRadius: BorderRadius.circular(18),
      blur: 12,
      child: SizedBox(
        height: 44,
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
                          Icon(segment.icon, color: isSelected ? Colors.white : palette.slateLight, size: 17),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              segment.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: isSelected ? Colors.white : palette.foreground,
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
      ),
    );
  }

  /// Bare HH:mm for the chart axis — the live-vitals timestamp format
  /// (seconds + AM/PM) is too wide to repeat several times across a
  /// narrow mobile chart without labels colliding.
  String _formatChartTime(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return "${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}";
  }

  LineChartData _getChartData(List<VitalsHistoryPoint> points, AppPalette palette) {
    final color = _selectedTrendTab == 0 ? AppColors.danger : palette.primary;
    final spots = points.asMap().entries.map((e) {
      final value = _selectedTrendTab == 0 ? e.value.heartRate : e.value.spo2;
      return FlSpot(e.key.toDouble(), value.toDouble());
    }).toList();

    // Cap the bottom axis to ~5 labels regardless of point count (up to
    // 50 points come back from historyStream()) — labelling every point
    // packed them tightly enough to overlap on a phone-width chart.
    final labelStep = (points.length / 5).ceil().clamp(1, points.length);
    final lastIndex = points.length - 1;

    return LineChartData(
      // fl_chart's default grid is a fixed light grey that disappears on a
      // dark card — derive it from the theme's text color instead.
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (value) => FlLine(
          color: palette.slateLight.withValues(alpha: 0.25),
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: 1,
            reservedSize: 24,
            getTitlesWidget: (value, meta) {
              final i = value.toInt();
              if (i < 0 || i >= points.length) return const SizedBox.shrink();
              if (i % labelStep != 0 && i != lastIndex) return const SizedBox.shrink();
              return Text(_formatChartTime(points[i].timestamp),
                  style: TextStyle(color: palette.slateLight, fontSize: 10));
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
    final palette = _palette;
    return SingleChildScrollView(
      padding: _tabPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_vitals.isDanger) ...[
            _buildFigmaNotificationCard(
              palette: palette,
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
                  boxShadow: palette.buttonShadow(AppColors.danger),
                ),
                child: LanternButton(
                  borderRadius: BorderRadius.circular(14),
                  glowColor: Colors.white,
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
            const SizedBox(height: 20),
          ],
          StreamBuilder<List<AlertEntry>>(
            stream: _vitalsService.alertsStream(),
            builder: (context, snapshot) {
              final alerts = snapshot.data ?? [];

              if (alerts.isEmpty && !_vitals.isDanger) {
                return GlassCard(
                  palette: palette,
                  padding: const EdgeInsets.all(36),
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: palette.primarySoft, shape: BoxShape.circle),
                        child: Icon(Icons.notifications_off_outlined, color: palette.primary.withValues(alpha: 0.6), size: 32),
                      ),
                      const SizedBox(height: 16),
                      Text('No alerts yet', style: TextStyle(color: palette.foreground, fontWeight: FontWeight.w600, fontSize: 14.5)),
                      const SizedBox(height: 4),
                      Text('You\'ll see fall alerts and threshold warnings here.', style: TextStyle(color: palette.slateLight, fontSize: 12.5)),
                    ],
                  ),
                );
              }

              return Column(
                children: alerts.map((alert) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildFigmaNotificationCard(
                      palette: palette,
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
    required AppPalette palette,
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
    // not to keep shouting at things already handled. Critical/warning
    // keep their semantic hue constant across themes so alert meaning
    // never shifts with the brand theme.
    late final Color primaryThemeColor;
    late final Color backgroundThemeColor;
    late final Color borderThemeColor;
    late final Color titleColor;
    late final bool isGlass; // true = translucent glass card, false = opaque alert tint

    if (resolved) {
      primaryThemeColor = palette.slateLight;
      backgroundThemeColor = palette.glassSurface;
      borderThemeColor = palette.glassBorder;
      titleColor = palette.slate;
      isGlass = true;
    } else {
      switch (severity) {
        case 'critical':
          primaryThemeColor = AppColors.danger;
          backgroundThemeColor = palette.dangerSoft;
          borderThemeColor = AppColors.danger.withValues(alpha: 0.25);
          titleColor = palette.dangerStrong;
          isGlass = false;
          break;
        case 'warning':
          primaryThemeColor = palette.isDark ? const Color(0xFFD9A441) : const Color(0xFFB45309);
          backgroundThemeColor = palette.isDark ? const Color(0xFF272014) : const Color(0xFFFEF3C7);
          borderThemeColor = const Color(0xFFF59E0B).withValues(alpha: palette.isDark ? 0.22 : 0.3);
          titleColor = palette.isDark ? const Color(0xFFE8C07A) : const Color(0xFF92400E);
          isGlass = false;
          break;
        default:
          primaryThemeColor = palette.primary;
          backgroundThemeColor = palette.glassSurface;
          borderThemeColor = palette.glassBorder;
          titleColor = palette.foreground;
          isGlass = true;
      }
    }

    return GlassCard(
      palette: palette,
      padding: const EdgeInsets.all(22),
      borderRadius: BorderRadius.circular(22),
      tint: backgroundThemeColor,
      borderColor: borderThemeColor,
      blur: isGlass ? 16 : 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: resolved ? palette.primarySoft : palette.wellSurface,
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
                      style: TextStyle(color: palette.slate, fontSize: 12.5, height: 1.4),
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
              Text(time, style: TextStyle(color: palette.slateLight, fontSize: 11.5, fontWeight: FontWeight.w600)),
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
    final palette = _palette;
    return SingleChildScrollView(
      padding: _tabPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StreamBuilder<DeviceHealth>(
            stream: _vitalsService.deviceHealthStream(),
            builder: (context, snapshot) {
              final device = snapshot.data ?? DeviceHealth();

              if (!device.hasData) {
                return GlassCard(
                  palette: palette,
                  padding: const EdgeInsets.all(36),
                  borderRadius: BorderRadius.circular(24),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: palette.primarySoft, shape: BoxShape.circle),
                        child: Icon(Icons.watch_outlined, color: palette.primary.withValues(alpha: 0.6), size: 32),
                      ),
                      const SizedBox(height: 16),
                      Text('Waiting for device connection', style: TextStyle(color: palette.foreground, fontWeight: FontWeight.w600, fontSize: 14.5)),
                      const SizedBox(height: 4),
                      Text(
                        'Diagnostics will appear once your MediWrist wristband connects.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: palette.slateLight, fontSize: 12.5),
                      ),
                    ],
                  ),
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final battery = device.batteryPercent ?? 0;
                  final hardwareCards = [
                    _buildDiagnosticCard(
                        palette,
                        'Hardware Power',
                        '$battery%',
                        Icons.battery_charging_full_rounded,
                        const Color(0xFF3B82F6),
                        battery > 20 ? 'Battery level is good' : 'Low power warning!'
                    ),
                    _buildDiagnosticCard(
                        palette,
                        'Signal Strength',
                        device.signalStrength ?? 'Unknown',
                        Icons.bluetooth_connected_rounded,
                        device.connected ? palette.safe : palette.slateLight,
                        device.connected ? 'Connected via BLE Loop' : 'Not connected'
                    ),
                  ];

                  // Two diagnostics, always side by side — stacking them
                  // pushed the sync panel below the fold on a phone.
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: hardwareCards[0]),
                        const SizedBox(width: 14),
                        Expanded(child: hardwareCards[1]),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 24),
          GlassCard(
            palette: palette,
            padding: const EdgeInsets.all(24),
            borderRadius: BorderRadius.circular(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hardware Integration Panel', style: AppText.theme.titleLarge!.copyWith(color: palette.foreground)),
                const SizedBox(height: 8),
                Text(
                  'Manually request a diagnostic state sync between your ESP32 board and the live Firebase cloud streaming endpoints.',
                  style: TextStyle(color: palette.slate, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: palette.primaryGradient,
                      boxShadow: palette.buttonShadow(palette.primary),
                    ),
                    child: LanternButton(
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
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDiagnosticCard(AppPalette palette, String title, String status, IconData icon, Color accentColor, String footer) {
    return GlassCard(
      palette: palette,
      padding: const EdgeInsets.all(18),
      borderRadius: BorderRadius.circular(22),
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
                  style: TextStyle(color: palette.slateLight, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: palette.iconWash(accentColor), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: accentColor, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            status,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.sora(fontSize: 21, fontWeight: FontWeight.w700, color: palette.foreground),
          ),
          const SizedBox(height: 10),
          Text(footer, style: TextStyle(color: palette.slateLight, fontSize: 12, fontWeight: FontWeight.w500)),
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
  final AppPalette palette;
  final int seconds;
  final Future<void> Function() onExpire;
  final Future<void> Function() onCancel;
  final Future<void> Function() onCallNow;

  const _FallCountdownDialog({
    required this.palette,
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
    final palette = widget.palette;
    // Semantic danger red stays constant regardless of theme — this is a
    // safety-critical alert, not a place for brand-color variation.
    return GlassDialog(
      palette: palette,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.report_problem_rounded, color: AppColors.danger, size: 28),
              const SizedBox(width: 10),
              Text('Fall Detected', style: TextStyle(color: palette.dangerStrong, fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Contacting the patient automatically in',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.slate, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Text(
            '$_secondsLeft',
            style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: AppColors.danger),
          ),
          Text('seconds', style: TextStyle(color: palette.slateLight, fontSize: 12)),
          const SizedBox(height: 16),
          Text(
            'If this was a false alarm, tap "I\'m OK" to cancel.',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.slate, fontSize: 12),
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: () => _finish(widget.onCancel),
                child: Text("I'm OK — Cancel", style: TextStyle(color: palette.safeStrong, fontWeight: FontWeight.bold)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                onPressed: () => _finish(widget.onCallNow),
                icon: const Icon(Icons.call_rounded, size: 16, color: Colors.white),
                label: const Text('Call Now', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
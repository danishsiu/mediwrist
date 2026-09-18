import 'dart:async';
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
import 'audit_service.dart';
import 'care_errors.dart';
import 'care_theme.dart';
import 'care_widgets.dart';
import 'caregiver/alerts_view.dart';
import 'caregiver/device_view.dart';
import 'caregiver/fall_countdown_dialog.dart';
import 'caregiver/monitor_view.dart';
import 'caregiver/trends_view.dart';
import 'theme_controller.dart';
import 'theme_palette.dart';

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

  /// Titles shown in the top bar, indexed by tab — each one echoes its
  /// navigation label so the caregiver always knows where they are. Kept
  /// next to the nav items below so a new tab can't be added unnamed.
  static const List<String> _pageTitles = ['Live vitals', 'Trends', 'Alerts', 'Device', 'Profile'];

  StreamSubscription<CurrentVitals>? _vitalsSub;
  StreamSubscription<VitalThresholds>? _thresholdsSub;
  VitalThresholds _thresholds = VitalThresholds();
  bool _hrAlertActive = false;
  bool _spo2AlertActive = false;
  CurrentVitals _vitals = CurrentVitals();
  String _lastUpdatedTime = '--:--:--';
  bool _resettingAlert = false;
  bool _clearingAlerts = false;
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
        final title = message.notification?.title ?? 'MediWrist alert';
        final body = message.notification?.body ?? '';
        showCareSnack(context, _palette, body.isEmpty ? title : '$title\n$body', tone: SnackTone.error);
      },
    );

    // Keeps fall detection alive when the app is backgrounded, by
    // running an independent listener inside a persistent Android
    // foreground service — otherwise Android's Doze battery-saving
    // mode can delay or suspend the in-app listener above.
    initializeBackgroundService()
        .then((_) {
          return startMonitoringService();
        })
        .then((_) {
          debugPrint('MediWrist: background monitoring service started successfully');
        })
        .catchError((e, stack) {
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
  /// (e.g. offline), the app just keeps the default Purple theme — same as
  /// the app's behavior before theming existed.
  Future<void> _loadThemePreference(ThemeController controller) async {
    try {
      final settings = await _profileService.fetchSettings();
      if (mounted) {
        controller.applyStored(themeId: settings.themeMode, brightnessId: settings.brightnessMode);
      }
    } catch (e) {
      debugPrint('MediWrist: failed to load theme preference: $e');
    }
  }

  String _formatTime(int ms) {
    final now = DateTime.fromMillisecondsSinceEpoch(ms);
    String period = now.hour >= 12 ? 'PM' : 'AM';
    int hour12 = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    return "$hour12:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')} $period";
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
        message:
            'Heart rate reading of ${vitals.heartRate} BPM is outside the configured safe range (${_thresholds.minHeartRate}-${_thresholds.maxHeartRate} BPM).',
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
          child: FallCountdownDialog(
            palette: palette,
            seconds: 30,
            onExpire: () async {
              // No response in time — place the call automatically,
              // without requiring anyone to tap anything.
              await AuditService().logEvent(
                type: 'ALERT',
                message: 'Auto-call to patient triggered: no response to fall alert within 30 seconds',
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
          showCareSnack(
            context,
            _palette,
            'No patient phone number saved. Add one in Profile first.',
            tone: SnackTone.error,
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
          showCareSnack(
            context,
            _palette,
            'Phone permission is off, so the dialer is opening instead. Turn it on in Settings for automatic calls.',
          );
        }
      }

      final uri = Uri(scheme: 'tel', path: number);
      final launched = await launchUrl(uri);

      if (!launched && mounted) {
        showCareSnack(context, _palette, "Couldn’t open the dialer. Call $number from another phone.", tone: SnackTone.error);
      }
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: "Couldn’t start the call. Try again, or dial the patient’s number yourself."),
          tone: SnackTone.error,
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
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: "Couldn’t mark the patient as safe. Check your connection and try again."),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _resettingAlert = false);
    }
  }

  Future<void> _clearAcknowledgedAlerts() async {
    if (!await confirmCareClearAlerts(context)) return;
    setState(() => _clearingAlerts = true);
    try {
      final cleared = await _vitalsService.clearAcknowledgedAlerts();
      if (mounted) {
        showCareSnack(context, _palette, cleared == 1 ? 'Cleared 1 alert' : 'Cleared $cleared alerts');
      }
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t clear the alerts. Check your connection and try again.'),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _clearingAlerts = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: careOverlayStyle(palette, navigationBar: palette.plate, onBand: true),
      child: Scaffold(
        backgroundColor: palette.canvas,
        appBar: CareTopBar(
          palette: palette,
          title: _pageTitles[_currentIndex],
          onOpenProfile: () => setState(() => _currentIndex = 4),
          onLogout: () async {
            if (!await confirmCareLogout(context)) return;
            await stopMonitoringService();
            await FirebaseAuth.instance.signOut();
          },
        ),
        body: WardBackdrop(
          palette: palette,
          resetKey: _currentIndex,
          child: CareTabSwitcher(index: _currentIndex, child: _buildTab(_currentIndex, palette)),
        ),
        bottomNavigationBar: CareNavigationBar(
          palette: palette,
          selectedIndex: _currentIndex,
          onSelected: (index) => setState(() => _currentIndex = index),
          // Surfaces an in-progress fall alert on the Alerts tab from
          // anywhere in the app.
          alertLit: _vitals.isDanger,
        ),
      ),
    );
  }

  // --- TAB 2: TRENDS (real historical data) ---
  int _selectedTrendTab = 0; // 0 for Heart Rate, 1 for SpO2

  // --- TAB 4: DEVICE (real Firebase stream) ---
  bool _isSyncing = false;

  Future<void> _requestDeviceSync() async {
    setState(() => _isSyncing = true);
    try {
      await _vitalsService.requestDeviceSync();
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  /// Builds only the visible tab — the live vitals stream rebuilds this
  /// screen often, and the other four don't need to rebuild with it.
  Widget _buildTab(int index, AppPalette palette) {
    switch (index) {
      case 0:
        return MonitorView(
          palette: palette,
          vitals: _vitals,
          thresholds: _thresholds,
          lastUpdated: _lastUpdatedTime,
          contacting: _contactingPatient,
          resetting: _resettingAlert,
          onCallPatient: _contactPatient,
          onMarkSafe: _dismissAlert,
        );
      case 1:
        return StreamBuilder<List<VitalsHistoryPoint>>(
          stream: _vitalsService.historyStream(),
          builder: (context, snapshot) => TrendsView(
            palette: palette,
            points: snapshot.data ?? [],
            loading: !snapshot.hasData && !snapshot.hasError,
            thresholds: _thresholds,
            metric: _selectedTrendTab,
            onMetricChanged: (i) => setState(() => _selectedTrendTab = i),
          ),
        );
      case 2:
        return StreamBuilder<List<AlertEntry>>(
          stream: _vitalsService.alertsStream(),
          builder: (context, snapshot) => AlertsView(
            palette: palette,
            alerts: snapshot.data ?? [],
            loading: !snapshot.hasData && !snapshot.hasError,
            isDanger: _vitals.isDanger,
            contacting: _contactingPatient,
            resetting: _resettingAlert,
            onCallPatient: _contactPatient,
            onMarkSafe: _dismissAlert,
            onAcknowledge: _vitalsService.resolveAlert,
            onClearAcknowledged: _clearAcknowledgedAlerts,
            clearing: _clearingAlerts,
          ),
        );
      case 3:
        return StreamBuilder<DeviceHealth>(
          stream: _vitalsService.deviceHealthStream(),
          builder: (context, snapshot) => DeviceView(
            palette: palette,
            device: snapshot.data ?? DeviceHealth(),
            loading: !snapshot.hasData && !snapshot.hasError,
            syncing: _isSyncing,
            onRequestSync: _requestDeviceSync,
          ),
        );
      default:
        return const ProfileScreen();
    }
  }
}

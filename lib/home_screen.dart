import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:mediwrist_caller/mediwrist_caller.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'profile_screen.dart';
import 'profile_service.dart';
import 'vitals_service.dart';
import 'notification_service.dart';
import 'background_service.dart';
import 'audit_service.dart';
import 'care_errors.dart';
import 'care_format.dart';
import 'device_link.dart';
import 'caregiver/alerts_view.dart';
import 'caregiver/device_view.dart';
import 'caregiver/fall_countdown_dialog.dart';
import 'caregiver/monitor_view.dart';
import 'caregiver/trends_view.dart';
import 'theme/mediwrist_theme.dart';
import 'theme_controller.dart';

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
  static const List<String> _pageTitles = ['Live Vitals', 'Trends', 'Alerts', 'Device', 'Profile'];

  StreamSubscription<CurrentVitals>? _vitalsSub;
  StreamSubscription<VitalThresholds>? _thresholdsSub;
  StreamSubscription<DeviceHealth>? _deviceSub;
  DeviceHealth _device = DeviceHealth();
  bool _deviceLoaded = false;

  /// Re-reads the clock once a minute, so "Updated 9:36 AM" becomes
  /// "Yesterday, 9:36 AM" and an old reading is marked as not current
  /// without waiting for a new one to arrive.
  Timer? _clock;
  bool _acknowledgingAll = false;
  TrendWindow _trendWindow = TrendWindow.latest;
  VitalThresholds _thresholds = VitalThresholds();
  bool _hrAlertActive = false;
  bool _spo2AlertActive = false;
  CurrentVitals _vitals = CurrentVitals();
  String _lastUpdatedTime = '--:--';
  bool _resettingAlert = false;
  bool _clearingAlerts = false;
  bool _fallDialogShown = false;

  /// Whether the current fall is still on, for the countdown dialog.
  final ValueNotifier<bool> _fallActive = ValueNotifier(false);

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
        _refreshUpdatedTime();
      });

      if (vitals.isDanger && !wasDanger && !_fallDialogShown) {
        // A new fall event just started — show the countdown. Guarded by
        // _fallDialogShown so it only fires once per danger episode, not
        // on every subsequent vitals update while still in Danger state.
        _fallDialogShown = true;
        _fallActive.value = true;
        HapticFeedback.vibrate();
        _onFallStarted();
      } else if (!vitals.isDanger) {
        // Status cleared (either by the user or externally) — allow the
        // dialog to trigger again if a new fall happens later.
        _fallDialogShown = false;
        _fallActive.value = false;
        if (wasDanger) _stopFallSiren();
      }

      _checkThresholdBreach(vitals);
    });

    // One subscription for the wristband's health: Device shows it, and
    // the Vitals footer reads its connection flag.
    _deviceSub = _vitalsService.deviceHealthStream().listen((device) {
      if (!mounted) return;
      setState(() {
        _device = device;
        _deviceLoaded = true;
      });
    });

    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      final before = (_lastUpdatedTime, readingIsStale(_vitals.lastUpdated, DateTime.now()));
      _refreshUpdatedTime();
      // Only rebuild when the minute actually changed what Vitals says.
      if ((_lastUpdatedTime, readingIsStale(_vitals.lastUpdated, DateTime.now())) != before) setState(() {});
    });

    _notificationService.initialize(
      onForegroundMessage: (RemoteMessage message) {
        if (!mounted) return;
        final title = message.notification?.title ?? 'MediWrist alert';
        final body = message.notification?.body ?? '';
        showMwSnack(context, _palette, body.isEmpty ? title : '$title\n$body', tone: SnackTone.error);
      },
    );

    // Keeps fall detection alive when the app is backgrounded, by
    // running an independent listener inside a persistent Android
    // foreground service — otherwise Android's Doze battery-saving
    // mode can delay or suspend the in-app listener above.
    initializeBackgroundService()
        .then((_) async {
          // Asked now, while the app is open, so a fall can be answered
          // with a call later even if nobody opens the app.
          if (!kIsWeb && Platform.isAndroid && !await Permission.phone.isGranted) {
            await Permission.phone.request();
          }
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
    _deviceSub?.cancel();
    _clock?.cancel();
    _fallActive.dispose();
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
  /// (e.g. offline), the app just keeps the default colourway (teal),
  /// same as the app's behavior before theming existed.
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

  void _refreshUpdatedTime() {
    if (_vitals.lastUpdated case final at?) _lastUpdatedTime = careUpdatedTime(at);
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

  /// On Android the monitoring service already shows the fall notification,
  /// runs the countdown and places the call, with or without the app open;
  /// the dialog here mirrors it and hands its keys to the service, so the
  /// patient is never called twice. Elsewhere the app does it all itself.
  Future<void> _onFallStarted() async {
    final serviceOwns = await monitoringServiceRunning();
    debugPrint('MediWrist: fall seen by the app; service owns the countdown: $serviceOwns');
    if (!serviceOwns) _showFallSystemNotification();
    await _showFallCountdownDialog(serviceOwns: serviceOwns);
  }

  Future<void> _showFallCountdownDialog({required bool serviceOwns}) async {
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
            seconds: kFallCountdown.inSeconds,
            active: _fallActive,
            onExpire: () async {
              // No response in time: the patient is called automatically,
              // without anyone tapping anything.
              if (serviceOwns) return;
              await AuditService().logEvent(
                type: 'ALERT',
                message: 'Auto-call to patient triggered: no response to fall alert within ${kFallCountdown.inSeconds} seconds',
              );
              await _stopFallSiren();
              await _contactPatient();
            },
            onCancel: () async {
              // User confirmed they're OK — clear the alert back to Safe.
              await _dismissAlert();
            },
            onCallNow: () async {
              if (serviceOwns) {
                FlutterBackgroundService().invoke('fallCallNow');
              } else {
                await _stopFallSiren();
                await _contactPatient();
              }
            },
          ),
        );
      },
    );
  }

  /// Takes the fall alert down, the only way Android stops its siren early,
  /// so it never plays over the call or after the fall is cleared. The
  /// monitoring service does this for its own alert; without the service,
  /// the alert is the app's (clearing it twice does no harm).
  Future<void> _stopFallSiren() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await CareAlerts.clearFall();
    } catch (e) {
      debugPrint('Could not clear the fall alert: $e');
    }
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
          showMwSnack(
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
          final placed = await MediwristCaller.placeCall(number);
          if (placed) {
            return; // call placed directly, no dialer tap needed
          }
        }
        // Permission denied, or the direct-call plugin failed — fall
        // through to the dialer-open fallback below so the user still
        // has a manual path.
        if (mounted && !status.isGranted) {
          showMwSnack(
            context,
            _palette,
            'Phone permission is off, so the dialer is opening instead. Turn it on in Settings for automatic calls.',
          );
        }
      }

      final uri = Uri(scheme: 'tel', path: number);
      final launched = await launchUrl(uri);

      if (!launched && mounted) {
        showMwSnack(context, _palette, "Couldn’t open the dialer. Call $number from another phone.", tone: SnackTone.error);
      }
    } catch (e) {
      if (mounted) {
        showMwSnack(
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
        showMwSnack(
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

  Future<void> _acknowledgeAll(List<String> ids) async {
    HapticFeedback.lightImpact();
    setState(() => _acknowledgingAll = true);
    try {
      await _vitalsService.resolveAlerts(ids);
    } catch (e) {
      if (mounted) {
        showMwSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t acknowledge the alerts. Check your connection and try again.'),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _acknowledgingAll = false);
    }
  }

  Future<void> _clearAcknowledgedAlerts() async {
    if (!await confirmCareClearAlerts(context)) return;
    setState(() => _clearingAlerts = true);
    try {
      final cleared = await _vitalsService.clearAcknowledgedAlerts();
      if (mounted) {
        showMwSnack(context, _palette, cleared == 1 ? 'Cleared 1 alert' : 'Cleared $cleared alerts');
      }
    } catch (e) {
      if (mounted) {
        showMwSnack(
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
      value: mwOverlayStyle(palette),
      child: Scaffold(
        backgroundColor: palette.body,
        appBar: MwTopBar(
          palette: palette,
          title: _pageTitles[_currentIndex],
          // Vitals and Alerts lead with the fall panel itself; every other
          // tab says it in the header, in words, not only as the nav dot.
          fall: _vitals.isDanger && _currentIndex != 0 && _currentIndex != 2,
          // Log out lives in Profile only: it stops this phone's fall
          // monitoring, so it doesn't sit one tap away on every tab.
        ),
        body: MwTabSwitcher(index: _currentIndex, child: _buildTab(_currentIndex, palette)),
        bottomNavigationBar: MwNavigationBar(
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
  bool _requestingSetup = false;

  Future<void> _requestWristbandSetup() async {
    if (!await confirmWristbandSetup(context)) return;
    setState(() => _requestingSetup = true);
    try {
      await _vitalsService.requestWristbandSetup();
    } catch (e) {
      if (mounted) {
        showMwSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t reach the wristband. Check your connection and try again.'),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _requestingSetup = false);
    }
  }

  Future<void> _requestDeviceSync() async {
    setState(() => _isSyncing = true);
    try {
      await _vitalsService.requestDeviceSync();
    } catch (e) {
      if (mounted) {
        showMwSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t reach the wristband. Check your connection and try again.'),
          tone: SnackTone.error,
        );
      }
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
          stale: readingIsStale(_vitals.lastUpdated, DateTime.now()),
          link: deviceLink(device: _device, lastReading: _vitals.lastUpdated, now: DateTime.now()),
          contacting: _contactingPatient,
          resetting: _resettingAlert,
          onCallPatient: _contactPatient,
          onMarkSafe: _dismissAlert,
          onOpenTrend: (metric) => setState(() {
            _selectedTrendTab = metric;
            _currentIndex = 1;
          }),
        );
      case 1:
        final span = _trendWindow.span;
        return StreamBuilder<List<VitalsHistoryPoint>>(
          // A new window starts from nothing rather than showing the last
          // window's readings under the new window's name.
          key: ValueKey(_trendWindow),
          stream: _vitalsService.historyStream(since: span == null ? null : DateTime.now().subtract(span)),
          builder: (context, snapshot) => TrendsView(
            palette: palette,
            points: snapshot.data ?? [],
            loading: !snapshot.hasData && !snapshot.hasError,
            thresholds: _thresholds,
            metric: _selectedTrendTab,
            onMetricChanged: (i) => setState(() => _selectedTrendTab = i),
            window: _trendWindow,
            onWindowChanged: (w) => setState(() => _trendWindow = w),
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
            onAcknowledgeAll: _acknowledgeAll,
            acknowledgingAll: _acknowledgingAll,
            onClearAcknowledged: _clearAcknowledgedAlerts,
            clearing: _clearingAlerts,
          ),
        );
      case 3:
        return DeviceView(
          palette: palette,
          device: _device,
          loading: !_deviceLoaded,
          syncing: _isSyncing,
          link: deviceLink(device: _device, lastReading: _vitals.lastUpdated, now: DateTime.now()),
          onRequestSync: _requestDeviceSync,
          onRequestSetup: _requestWristbandSetup,
          requestingSetup: _requestingSetup,
          now: DateTime.now(),
        );
      default:
        return const ProfileScreen();
    }
  }
}

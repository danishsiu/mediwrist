import 'dart:async';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mediwrist_caller/mediwrist_caller.dart';
import 'audit_service.dart';
import 'firebase_options.dart';
import 'notification_service.dart';
import 'profile_service.dart';
import 'vitals_service.dart';

const String _kServiceChannelId = 'mediwrist_monitoring_v2';

/// Sets up (but does not yet start) the persistent monitoring service.
/// Call once, early, e.g. right after login in HomeScreen.initState.
///
/// The service is what makes alerts work with the app closed (2026-10-07):
/// it watches the patient's readings itself, shows the fall alert with its
/// 15-second countdown and the reading alerts, and when nobody answers a
/// fall in time it calls the patient (through Android's telephony service,
/// which needs no app screen). A high-priority push from the server starts
/// it again if Android stopped it (see firebaseMessagingBackgroundHandler).
Future<void> initializeBackgroundService() async {
  // The service plugin expects its channel to exist before it posts to it;
  // some Android skins won't create a working one themselves, which crashes
  // with "Bad notification for startForeground".
  final localNotifications = FlutterLocalNotificationsPlugin();
  const channel = AndroidNotificationChannel(
    _kServiceChannelId,
    'MediWrist monitoring',
    description: 'Keeps fall alerts working while the app is in the background',
    importance: Importance.low,
  );
  await localNotifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: _onServiceStart,
      autoStart: false,
      // Android 14+ forbids starting a dataSync foreground service from the
      // boot broadcast and crashes the app if the plugin tries. After a
      // reboot the service starts again when the app opens, or when the
      // server's next alert push arrives.
      autoStartOnBoot: false,
      isForegroundMode: true,
      notificationChannelId: _kServiceChannelId,
      initialNotificationTitle: 'MediWrist monitoring',
      initialNotificationContent: 'Watching for falls and readings out of range',
      foregroundServiceTypes: [AndroidForegroundType.dataSync],
    ),
    iosConfiguration: IosConfiguration(autoStart: false, onForeground: _onServiceStart, onBackground: _onIosBackground),
  );
}

Future<void> startMonitoringService() async {
  final service = FlutterBackgroundService();
  final isRunning = await service.isRunning();
  if (!isRunning) {
    await service.startService();
  }
}

Future<void> stopMonitoringService() async {
  final service = FlutterBackgroundService();
  service.invoke('stopService');
}

/// Whether the monitoring service is watching on this phone, so the open
/// app leaves the countdown and the call to it rather than doubling them.
Future<bool> monitoringServiceRunning() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    return await FlutterBackgroundService().isRunning();
  } catch (_) {
    return false;
  }
}

@pragma('vm:entry-point')
Future<bool> _onIosBackground(ServiceInstance service) async {
  // iOS gives apps no lasting background time and never lets one place a
  // call by itself, so this stub exists only so iOS builds compile.
  return true;
}

@pragma('vm:entry-point')
void _onServiceStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  if (service is AndroidServiceInstance) {
    service.setAsForegroundService();
  }

  final watch = _CareWatch();
  service.on('stopService').listen((_) async {
    await watch.stop();
    service.stopSelf();
  });
  service.on('fallCallNow').listen((_) => watch.callNow());
  service.on('serverPush').listen((event) => watch.onServerPush(event?['tag'] as String? ?? ''));

  try {
    await watch.start();
  } catch (e, stack) {
    debugPrint('MediWrist: monitoring could not start: $e\n$stack');
  }
}

/// The service's watch over one patient: falls and readings, as they
/// arrive from the database.
class _CareWatch {
  static const _databaseUrl = 'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app';

  /// A fall older than this when the service first sees it isn't counted
  /// down to a call: it happened long ago and was simply never cleared.
  static const _freshFall = Duration(minutes: 10);

  StreamSubscription<DatabaseEvent>? _vitalsSub;
  StreamSubscription<DatabaseEvent>? _thresholdsSub;
  StreamSubscription<DatabaseEvent>? _personalThresholdsSub;
  VitalThresholds _thresholds = VitalThresholds();
  String? _uid;

  bool _fallActive = false;
  bool _fallCalled = false;
  Timer? _countdown;
  final Set<String> _abnormal = {};

  /// The fall alert on screen, kept so its siren can be sounded again.
  ({DateTime deadline, String name, String number})? _fallAlert;

  /// The fall alert is up, counting down, and no call has gone out yet.
  bool get _sirenOn {
    final alert = _fallAlert;
    return _fallActive && !_fallCalled && alert != null && DateTime.now().isBefore(alert.deadline);
  }

  Future<void> start() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    }
    final user =
        FirebaseAuth.instance.currentUser ??
        await FirebaseAuth.instance
            .authStateChanges()
            .firstWhere((u) => u != null)
            .timeout(const Duration(seconds: 20), onTimeout: () => null);
    if (user == null) {
      debugPrint('MediWrist: monitoring has no signed-in caregiver; nothing to watch');
      return;
    }
    _uid = user.uid;
    await CareAlerts.ensureReady();

    final db = FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: _databaseUrl).ref();
    // The caregiver's own ranges for this patient win over the admin's, as in VitalsService.
    Map<dynamic, dynamic>? globalMap;
    Map<dynamic, dynamic>? personalMap;
    _thresholdsSub = db.child('system_config/alert_thresholds').onValue.listen((event) {
      globalMap = event.snapshot.value as Map<dynamic, dynamic>?;
      _thresholds = VitalThresholds.fromMaps(globalMap, personalMap);
    });
    _personalThresholdsSub = db.child('patients/${user.uid}/settings/alert_thresholds').onValue.listen((event) {
      personalMap = event.snapshot.value as Map<dynamic, dynamic>?;
      _thresholds = VitalThresholds.fromMaps(globalMap, personalMap);
    });
    var first = true;
    _vitalsSub = db.child('patients/${user.uid}/current_vitals').onValue.listen((event) {
      final vitals = CurrentVitals.fromMap(event.snapshot.value as Map<dynamic, dynamic>?);
      _onVitals(vitals, first: first);
      first = false;
    });
    debugPrint('MediWrist: monitoring started for ${user.uid}');
  }

  Future<void> stop() async {
    _countdown?.cancel();
    await _vitalsSub?.cancel();
    await _thresholdsSub?.cancel();
    await _personalThresholdsSub?.cancel();
  }

  void _onVitals(CurrentVitals vitals, {required bool first}) {
    if (vitals.isDanger && !_fallActive) {
      final at = vitals.lastUpdated;
      final stale = first && at != null && DateTime.now().millisecondsSinceEpoch - at > _freshFall.inMilliseconds;
      _startFall(countDown: !stale);
    } else if (!vitals.isDanger && _fallActive) {
      _endFall();
    }
    _checkReadings(vitals);
  }

  Future<void> _startFall({required bool countDown}) async {
    debugPrint('MediWrist: monitoring saw a fall (countdown: $countDown)');
    _fallActive = true;
    _fallCalled = false;
    final deadline = DateTime.now().add(kFallCountdown);
    final (name, number) = await _patient();
    if (!_fallActive) return;
    _fallAlert = (deadline: deadline, name: name, number: number);
    await _showFallAlert();
    // The plain server push, if it got here first, gives way to this one.
    await FlutterLocalNotificationsPlugin().cancel(id: 0, tag: kFallPushTag);
    if (!countDown) return;
    _countdown?.cancel();
    _countdown = Timer(deadline.difference(DateTime.now()), () async {
      await AuditService().logEvent(
        type: 'ALERT',
        message: 'Auto-call to patient triggered: no response to fall alert within ${kFallCountdown.inSeconds} seconds',
      );
      await _call();
    });
  }

  void _endFall() {
    debugPrint('MediWrist: monitoring saw the fall cleared');
    _fallActive = false;
    _fallCalled = false;
    _fallAlert = null;
    _countdown?.cancel();
    CareAlerts.clearFall();
  }

  Future<void> _showFallAlert() {
    final alert = _fallAlert!;
    return CareAlerts.showFall(
      uid: _uid!,
      patientName: alert.name,
      patientNumber: alert.number,
      deadline: alert.deadline,
    );
  }

  /// A server push landed while this watch runs. The watch's own alert says
  /// the same thing, so the push is cleared, but not at once while the fall
  /// siren sounds: Android plays one notification sound at a time, so the
  /// push has taken the siren over, and clearing it would cut the siren
  /// short. The fall alert is sounded again first (two seconds on, since
  /// Android mutes an app's alerts that come less than a second apart), and
  /// the push is cleared once the alert has the sound back.
  Future<void> onServerPush(String tag) async {
    // Still putting its own alert up: _startFall clears the push after.
    if (tag == kFallPushTag && _fallActive && _fallAlert == null) return;
    if (_sirenOn) {
      await Future.delayed(const Duration(seconds: 2));
      if (_sirenOn) {
        await _showFallAlert();
        await Future.delayed(const Duration(seconds: 1));
      }
    }
    await FlutterLocalNotificationsPlugin().cancel(id: 0, tag: tag);
  }

  /// "Call patient", from the notification or the open app.
  Future<void> callNow() async {
    if (!_fallActive) return;
    _countdown?.cancel();
    await _call();
  }

  Future<void> _call() async {
    if (!_fallActive || _fallCalled) return;
    _fallCalled = true;
    final (name, number) = await _patient();
    final placed = number.isNotEmpty && await MediwristCaller.placeCall(number);
    debugPrint('MediWrist: monitoring called the patient: $placed');
    await CareAlerts.showFallCalled(uid: _uid!, patientName: name, patientNumber: number, placed: placed);
  }

  Future<(String, String)> _patient() async {
    try {
      final profile = await ProfileService().fetchProfile();
      return (profile.name.isEmpty ? 'Patient' : profile.name, profile.contactNumber.trim());
    } catch (e) {
      debugPrint('MediWrist: could not read the patient profile: $e');
      return ('Patient', '');
    }
  }

  /// A reading crossing out of range buzzes once, with the ordinary buzz;
  /// it buzzes again only after it has come back into range.
  void _checkReadings(CurrentVitals v) {
    // No real reading yet: the zero defaults aren't abnormal.
    if (v.heartRate == 0 && v.spo2 == 0) return;
    final t = _thresholds;
    final range = '${t.minHeartRate}–${t.maxHeartRate}';
    _crossing(
      'hr',
      v.heartRate > t.maxHeartRate || v.heartRate < t.minHeartRate,
      title: v.heartRate > t.maxHeartRate ? 'Heart Rate High' : 'Heart Rate Low',
      body: 'Heart rate is ${v.heartRate} bpm, outside the safe range of $range bpm.',
    );
    _crossing(
      'spo2',
      v.spo2 < t.minSpo2,
      title: 'Blood Oxygen Low',
      body: 'Blood oxygen is ${v.spo2}%, below the safe level of ${t.minSpo2}%.',
    );
  }

  Future<void> _crossing(String kind, bool abnormal, {required String title, required String body}) async {
    if (abnormal && _abnormal.add(kind)) {
      final (name, _) = await _patient();
      // Its sound would replace the fall siren, so it comes in silently then.
      await CareAlerts.showVital(kind: kind, title: '$title: $name', body: body, silent: _sirenOn);
    } else if (!abnormal) {
      _abnormal.remove(kind);
    }
  }
}

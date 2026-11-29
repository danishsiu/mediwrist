import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'audit_service.dart';

// ============================================================
// FIREBASE JSON CONTRACT — this is what your ESP32/wristband
// hardware (or a Cloud Function relaying it) must write to.
// ============================================================
//
// /patients/{uid}/current_vitals
//   heartRate     : int      (BPM)
//   spo2          : int      (%)
//   motionStatus  : string   "Normal" | "Fall Detected"
//   deviceStatus  : string   "Safe" | "Danger"
//   lastUpdated   : int      (ms since epoch — use ServerValue.timestamp)
//
// /patients/{uid}/vitals_history/{pushId}
//   heartRate     : int
//   spo2          : int
//   timestamp     : int (ms since epoch)
//   (hardware/cloud function should push a new child here on every
//    reading, or at a fixed interval, so Trends has real data)
//
// /patients/{uid}/alerts/{pushId}
//   title         : string
//   message       : string
//   type          : string   "critical" | "warning" | "info"
//   timestamp     : int (ms since epoch)
//   resolved      : bool
//
// /patients/{uid}/device_health
//   batteryPercent  : int (0-100)
//   signalStrength  : string  "Excellent" | "Good" | "Poor" | "Offline"
//   connected       : bool
//   lastSync        : int (ms since epoch)
//   syncRequestedAt : int (ms since epoch) — app writes this when the
//                     user taps "Sync Device State"; hardware/cloud
//                     function should watch for changes here and
//                     respond by updating batteryPercent/lastSync.
//   setupRequestedAt : int — app writes this from "Open setup network";
//                     the band opens its setup network (as if BOOT were held)
//   setupOpenedAt   : int — the band writes this just before it does
//   setupNetwork    : string "MediWrist-XXXX" — the setup network's name
//
// /patients/{uid}/fcm_token
//   (string) — written by the app itself, read by a Cloud Function
//   to know where to send push notifications for this patient.
// ============================================================

class CurrentVitals {
  final int heartRate;
  final int spo2;
  final String motionStatus;
  final String deviceStatus;
  final int? lastUpdated;

  CurrentVitals({
    this.heartRate = 0,
    this.spo2 = 0,
    this.motionStatus = 'Normal',
    this.deviceStatus = 'Safe',
    this.lastUpdated,
  });

  bool get isDanger => deviceStatus == 'Danger';

  factory CurrentVitals.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return CurrentVitals();
    return CurrentVitals(
      heartRate: (map['heartRate'] as num?)?.toInt() ?? 0,
      spo2: (map['spo2'] as num?)?.toInt() ?? 0,
      motionStatus: map['motionStatus'] ?? 'Normal',
      deviceStatus: map['deviceStatus'] ?? 'Safe',
      lastUpdated: (map['lastUpdated'] as num?)?.toInt(),
    );
  }
}

class VitalsHistoryPoint {
  final int heartRate;
  final int spo2;
  final int timestamp;

  VitalsHistoryPoint({required this.heartRate, required this.spo2, required this.timestamp});

  factory VitalsHistoryPoint.fromMap(Map<dynamic, dynamic> map) {
    return VitalsHistoryPoint(
      heartRate: (map['heartRate'] as num?)?.toInt() ?? 0,
      spo2: (map['spo2'] as num?)?.toInt() ?? 0,
      timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
    );
  }
}

class AlertEntry {
  final String id;
  final String title;
  final String message;
  final String type; // critical | warning | info
  final int timestamp;
  final bool resolved;

  AlertEntry({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    required this.resolved,
  });

  factory AlertEntry.fromMap(String id, Map<dynamic, dynamic> map) {
    return AlertEntry(
      id: id,
      title: map['title'] ?? 'Alert',
      message: map['message'] ?? '',
      type: map['type'] ?? 'info',
      timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
      resolved: map['resolved'] ?? false,
    );
  }
}

class DeviceHealth {
  final int? batteryPercent;
  final String? signalStrength;
  final bool connected;
  final int? lastSync;
  final int? setupRequestedAt;
  final int? setupOpenedAt;
  final String? setupNetwork;

  DeviceHealth({
    this.batteryPercent,
    this.signalStrength,
    this.connected = false,
    this.lastSync,
    this.setupRequestedAt,
    this.setupOpenedAt,
    this.setupNetwork,
  });

  // A band without a battery divider never sends a charge, but its signal and sync time are real.
  bool get hasData => batteryPercent != null || signalStrength != null || lastSync != null;

  factory DeviceHealth.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return DeviceHealth();
    return DeviceHealth(
      batteryPercent: (map['batteryPercent'] as num?)?.toInt(),
      signalStrength: map['signalStrength'],
      connected: map['connected'] ?? false,
      lastSync: (map['lastSync'] as num?)?.toInt(),
      setupRequestedAt: (map['setupRequestedAt'] as num?)?.toInt(),
      setupOpenedAt: (map['setupOpenedAt'] as num?)?.toInt(),
      setupNetwork: map['setupNetwork'] as String?,
    );
  }
}

class VitalThresholds {
  final int minHeartRate;
  final int maxHeartRate;
  final int minSpo2;

  VitalThresholds({
    this.minHeartRate = 50,
    this.maxHeartRate = 120,
    this.minSpo2 = 92,
  });

  factory VitalThresholds.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return VitalThresholds();
    return VitalThresholds(
      minHeartRate: (map['minHeartRate'] as num?)?.toInt() ?? 50,
      maxHeartRate: (map['maxHeartRate'] as num?)?.toInt() ?? 120,
      minSpo2: (map['minSpo2'] as num?)?.toInt() ?? 92,
    );
  }

  /// The ranges that apply to one patient: whatever the caregiver set for
  /// them, field by field, and the admin's global value for anything they
  /// didn't. Keep functions/index.js (notifyOnAbnormalVitals) in step.
  factory VitalThresholds.fromMaps(Map<dynamic, dynamic>? global, Map<dynamic, dynamic>? personal) {
    final base = VitalThresholds.fromMap(global);
    return VitalThresholds(
      minHeartRate: (personal?['minHeartRate'] as num?)?.toInt() ?? base.minHeartRate,
      maxHeartRate: (personal?['maxHeartRate'] as num?)?.toInt() ?? base.maxHeartRate,
      minSpo2: (personal?['minSpo2'] as num?)?.toInt() ?? base.minSpo2,
    );
  }

  Map<String, dynamic> toMap() => {'minHeartRate': minHeartRate, 'maxHeartRate': maxHeartRate, 'minSpo2': minSpo2};

  /// What a caregiver may set. The heart-rate low must stay below the high
  /// by [minHeartGap], so the range can never close up or invert.
  static const heartRateFloor = 30;
  static const heartRateCeiling = 200;
  static const minHeartGap = 10;
  static const spo2Floor = 80;
  static const spo2Ceiling = 99;

  VitalThresholds copyWith({int? minHeartRate, int? maxHeartRate, int? minSpo2}) => VitalThresholds(
    minHeartRate: minHeartRate ?? this.minHeartRate,
    maxHeartRate: maxHeartRate ?? this.maxHeartRate,
    minSpo2: minSpo2 ?? this.minSpo2,
  );

  @override
  bool operator ==(Object other) =>
      other is VitalThresholds &&
      other.minHeartRate == minHeartRate &&
      other.maxHeartRate == maxHeartRate &&
      other.minSpo2 == minSpo2;

  @override
  int get hashCode => Object.hash(minHeartRate, maxHeartRate, minSpo2);
}

/// How hard a jolt the wristband needs to see before it checks for a fall,
/// in hundredths of a g so steps stay exact. The band reads it from
/// `patients/{uid}/settings/fall_detection/impactG` (in g) and clamps it to
/// the same span; keep both in step with `hardware/firmware/mediwrist_band`.
class FallSensitivity {
  static const standard = 250;
  static const floor = 150;
  static const ceiling = 600;
  static const step = 25;

  /// The number before " g": "2", "2.5", "1.75".
  static String label(int hundredths) =>
      (hundredths / 100).toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

class VitalsService {
  // Point this at your actual RTDB URL — same one used in profile_service.dart
  static const _databaseUrl =
      'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final DatabaseReference _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  ).ref();

  String? get uid => _auth.currentUser?.uid;

  DatabaseReference get _vitalsRef => _db.child('patients/$uid/current_vitals');
  DatabaseReference get _historyRef => _db.child('patients/$uid/vitals_history');
  DatabaseReference get _alertsRef => _db.child('patients/$uid/alerts');
  DatabaseReference get _deviceRef => _db.child('patients/$uid/device_health');
  DatabaseReference get _thresholdsRef => _db.child('system_config/alert_thresholds');

  /// Live current vitals — heart rate, SpO2, motion/device status.
  Stream<CurrentVitals> vitalsStream() {
    return _vitalsRef.onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      return CurrentVitals.fromMap(data);
    });
  }

  /// Historical readings, oldest first, for the Trends chart: the latest 50,
  /// or, given [since], every reading from that moment on (capped, so a
  /// week of frequent readings can't flood the phone).
  Stream<List<VitalsHistoryPoint>> historyStream({DateTime? since}) {
    final query = since == null
        ? _historyRef.orderByChild('timestamp').limitToLast(50)
        : _historyRef.orderByChild('timestamp').startAt(since.millisecondsSinceEpoch).limitToLast(2000);
    return query.onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return <VitalsHistoryPoint>[];
      final points = data.values
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => VitalsHistoryPoint.fromMap(m))
          .toList();
      points.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return points;
    });
  }

  /// Last 20 alerts, newest first.
  Stream<List<AlertEntry>> alertsStream() {
    return _alertsRef.orderByChild('timestamp').limitToLast(20).onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return <AlertEntry>[];
      final entries = data.entries
          .map((e) => AlertEntry.fromMap(e.key.toString(), e.value as Map<dynamic, dynamic>))
          .toList();
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return entries;
    });
  }

  /// Device battery/signal/connection state.
  Stream<DeviceHealth> deviceHealthStream() {
    return _deviceRef.onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      return DeviceHealth.fromMap(data);
    });
  }

  /// Writes the safety reset back to Firebase when the user dismisses
  /// a fall alert. The wristband firmware (or its cloud relay) should
  /// treat this as the authoritative "cleared" signal.
  Future<void> resetFallAlert() async {
    await _vitalsRef.update({
      'motionStatus': 'Normal',
      'deviceStatus': 'Safe',
    });
    await AuditService().logEvent(type: 'ALERT', message: 'Fall alert cleared and status reset to Safe');
  }

  /// Requests a device sync. Actual battery/signal refresh must come
  /// from hardware/a Cloud Function watching this field — the app
  /// only signals the request here.
  Future<void> requestDeviceSync() async {
    await _deviceRef.update({
      'syncRequestedAt': ServerValue.timestamp,
    });
    await AuditService().logEvent(type: 'SYNC', message: 'Device sync requested');
  }

  /// Asks the wristband to open its setup network, where its Wi-Fi and the
  /// account it reports to are changed. The band hears it on its next check
  /// (every 20 s) and is offline until the setup is saved or closes.
  Future<void> requestWristbandSetup() async {
    await _deviceRef.update({'setupRequestedAt': ServerValue.timestamp});
    await AuditService().logEvent(type: 'SYNC', message: 'Wristband setup network requested');
  }

  /// Marks a historical alert as acknowledged/resolved.
  Future<void> resolveAlert(String alertId) async {
    await _alertsRef.child(alertId).update({'resolved': true});
  }

  /// Marks several alerts acknowledged in one atomic write, so "Acknowledge
  /// all" can't leave half the list open on a dropped connection.
  Future<void> resolveAlerts(Iterable<String> alertIds) async {
    final updates = <String, Object?>{for (final id in alertIds) '$id/resolved': true};
    if (updates.isEmpty) return;
    await _alertsRef.update(updates);
  }

  /// Removes every acknowledged alert from the log in one atomic write,
  /// leaving the ones that still need attention untouched. Covers the
  /// whole log, not just the latest 20 on screen, so older acknowledged
  /// alerts don't slide into view afterwards. Returns how many went.
  Future<int> clearAcknowledgedAlerts() async {
    final data = (await _alertsRef.get()).value;
    if (data is! Map) return 0;
    final removals = <String, Object?>{
      for (final entry in data.entries)
        if (entry.value is Map && (entry.value as Map)['resolved'] == true) entry.key.toString(): null,
    };
    if (removals.isEmpty) return 0;
    await _alertsRef.update(removals);
    final n = removals.length;
    await AuditService().logEvent(type: 'ALERT', message: 'Cleared $n acknowledged alert${n == 1 ? '' : 's'}');
    return n;
  }

  /// The caregiver's own ranges for this patient. They sit with the other
  /// settings, which the caregiver already writes, and win over the admin's
  /// global ones field by field.
  DatabaseReference get _personalThresholdsRef => _db.child('patients/$uid/settings/alert_thresholds');

  /// Live thresholds for this patient: the admin's global ones (any
  /// authenticated user can read them, per RTDB rules; only admins change
  /// them) with the caregiver's own on top. Nothing is emitted until both
  /// have arrived, so a reading is never judged against half the answer.
  Stream<VitalThresholds> thresholdsStream() {
    late final StreamController<VitalThresholds> controller;
    StreamSubscription<DatabaseEvent>? globalSub;
    StreamSubscription<DatabaseEvent>? personalSub;
    Map<dynamic, dynamic>? global;
    Map<dynamic, dynamic>? personal;
    var haveGlobal = false;
    var havePersonal = false;
    void emit() {
      if (haveGlobal && havePersonal && !controller.isClosed) {
        controller.add(VitalThresholds.fromMaps(global, personal));
      }
    }

    controller = StreamController<VitalThresholds>(
      onListen: () {
        globalSub = _thresholdsRef.onValue.listen((event) {
          global = event.snapshot.value as Map<dynamic, dynamic>?;
          haveGlobal = true;
          emit();
        }, onError: controller.addError);
        personalSub = _personalThresholdsRef.onValue.listen((event) {
          personal = event.snapshot.value as Map<dynamic, dynamic>?;
          havePersonal = true;
          emit();
        }, onError: controller.addError);
      },
      onCancel: () async {
        await globalSub?.cancel();
        await personalSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Whether the caregiver has set their own ranges for this patient.
  Future<bool> hasPersonalThresholds() async => (await _personalThresholdsRef.get()).value is Map;

  Future<void> savePersonalThresholds(VitalThresholds thresholds) async {
    await _personalThresholdsRef.set(thresholds.toMap());
  }

  /// Back to the admin's ranges.
  Future<void> clearPersonalThresholds() async {
    await _personalThresholdsRef.remove();
  }

  DatabaseReference get _fallDetectionRef => _db.child('patients/$uid/settings/fall_detection');

  /// The impact the wristband treats as a possible fall, in hundredths of
  /// a g; the standard one when the caregiver never applied their own.
  Future<int> fetchFallImpact() async {
    final g = (await _fallDetectionRef.child('impactG').get()).value;
    if (g is! num) return FallSensitivity.standard;
    return (g * 100).round().clamp(FallSensitivity.floor, FallSensitivity.ceiling);
  }

  /// Written only when the caregiver presses Apply. The band picks it up
  /// on its next settings check (about every 20 s).
  Future<void> applyFallImpact(int hundredths) async {
    await _fallDetectionRef.set({'impactG': hundredths / 100, 'updatedAt': ServerValue.timestamp});
    await AuditService().logEvent(
      type: 'SETTINGS',
      message: 'Fall detection impact threshold set to ${FallSensitivity.label(hundredths)} g',
    );
  }

  /// Writes a real alert entry when a vitals reading crosses into
  /// abnormal range, per the current global thresholds.
  Future<void> pushThresholdAlert({required String title, required String message}) async {
    await _alertsRef.push().set({
      'title': title,
      'message': message,
      'type': 'warning',
      'timestamp': ServerValue.timestamp,
      'resolved': false,
    });
  }
}
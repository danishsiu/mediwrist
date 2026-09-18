import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'audit_service.dart';

class AlertThresholds {
  final int minHeartRate;
  final int maxHeartRate;
  final int minSpo2;

  AlertThresholds({
    this.minHeartRate = 50,
    this.maxHeartRate = 120,
    this.minSpo2 = 92,
  });

  factory AlertThresholds.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return AlertThresholds();
    return AlertThresholds(
      minHeartRate: (map['minHeartRate'] as num?)?.toInt() ?? 50,
      maxHeartRate: (map['maxHeartRate'] as num?)?.toInt() ?? 120,
      minSpo2: (map['minSpo2'] as num?)?.toInt() ?? 92,
    );
  }

  Map<String, dynamic> toMap() => {
    'minHeartRate': minHeartRate,
    'maxHeartRate': maxHeartRate,
    'minSpo2': minSpo2,
  };
}

class PatientSummary {
  final String uid;
  final String name;
  final String contactNumber;
  final int? batteryPercent;
  final String? signalStrength;
  final bool deviceConnected;
  final String deviceStatus; // "Safe" | "Danger" | "Unknown"
  final int unresolvedAlertCount;

  PatientSummary({
    required this.uid,
    this.name = '',
    this.contactNumber = '',
    this.batteryPercent,
    this.signalStrength,
    this.deviceConnected = false,
    this.deviceStatus = 'Unknown',
    this.unresolvedAlertCount = 0,
  });

  String get displayName => name.isEmpty ? 'Unnamed Patient' : name;

  factory PatientSummary.fromMap(String uid, Map<dynamic, dynamic> map) {
    final profile = map['profile'] as Map<dynamic, dynamic>?;
    final deviceHealth = map['device_health'] as Map<dynamic, dynamic>?;
    final currentVitals = map['current_vitals'] as Map<dynamic, dynamic>?;
    final alerts = map['alerts'] as Map<dynamic, dynamic>?;

    int unresolvedCount = 0;
    if (alerts != null) {
      for (final entry in alerts.values) {
        if (entry is Map && entry['resolved'] != true) {
          unresolvedCount++;
        }
      }
    }

    return PatientSummary(
      uid: uid,
      name: profile?['name'] ?? '',
      contactNumber: profile?['contactNumber'] ?? '',
      batteryPercent: (deviceHealth?['batteryPercent'] as num?)?.toInt(),
      signalStrength: deviceHealth?['signalStrength'],
      deviceConnected: deviceHealth?['connected'] ?? false,
      deviceStatus: currentVitals?['deviceStatus'] ?? 'Unknown',
      unresolvedAlertCount: unresolvedCount,
    );
  }
}

class AdminService {
  // Same database URL used everywhere else in the app.
  static const _databaseUrl =
      'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app';

  late final DatabaseReference _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  ).ref();

  DatabaseReference get _patientsRef => _db.child('patients');

  /// Live list of every registered patient, derived from a single
  /// deep read of /patients. Requires the signed-in user's UID to be
  /// present under /admins/ per the RTDB rules.
  Stream<List<PatientSummary>> patientsStream() {
    return _patientsRef.onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return <PatientSummary>[];
      return data.entries
          .map((e) => PatientSummary.fromMap(e.key.toString(), e.value as Map<dynamic, dynamic>))
          .toList();
    });
  }

  /// Real (not fabricated) Firebase Realtime Database connection status,
  /// using the special .info/connected path that every RTDB client gets.
  Stream<bool> connectionStatusStream() {
    return _db.child('.info/connected').onValue.map((event) => event.snapshot.value == true);
  }

  /// Admin action: forcibly unpairs a patient's wristband by clearing
  /// its device_health record. The wristband firmware would need to be
  /// re-paired (re-registered) to reconnect after this. Also clears any
  /// stale "Danger" vitals status left over from the unlinked device, so
  /// the patient's Live Monitor doesn't show a stuck fall alert for a
  /// device that no longer exists.
  Future<void> unlinkDevice(String patientUid) async {
    await _db.child('patients/$patientUid/device_health').remove();
    await _db.child('patients/$patientUid/current_vitals').update({
      'deviceStatus': 'Safe',
      'motionStatus': 'Normal',
    });
    await AuditService().logEvent(
      type: 'SYSTEM',
      message: 'Device unlinked from patient $patientUid by admin',
    );
  }

  DatabaseReference get _thresholdsRef => _db.child('system_config/alert_thresholds');
  DatabaseReference get _adminsRef => _db.child('admins');

  /// Live global alert threshold config, readable by any admin.
  Stream<AlertThresholds> alertThresholdsStream() {
    return _thresholdsRef.onValue.map((event) {
      return AlertThresholds.fromMap(event.snapshot.value as Map<dynamic, dynamic>?);
    });
  }

  Future<void> saveAlertThresholds(AlertThresholds thresholds) async {
    await _thresholdsRef.set(thresholds.toMap());
    await AuditService().logEvent(
      type: 'SYSTEM',
      message: 'Global alert thresholds updated (HR ${thresholds.minHeartRate}–${thresholds.maxHeartRate} bpm, SpO2 min ${thresholds.minSpo2}%)',
    );
  }

  /// Live map of every admin UID to their admin flag. Only readable by
  /// an existing admin, per RTDB rules.
  Stream<Map<String, bool>> adminsMapStream() {
    return _adminsRef.onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return <String, bool>{};
      return data.map((key, value) => MapEntry(key.toString(), value == true));
    });
  }

  /// Grants or revokes admin access for a given UID. Only an existing
  /// admin can call this successfully, per RTDB rules — this is how new
  /// admins get onboarded going forward without touching the Firebase
  /// Console directly.
  Future<void> setAdminStatus(String uid, bool isAdmin) async {
    await _adminsRef.child(uid).set(isAdmin);
    await AuditService().logEvent(
      type: 'AUTH',
      message: '${isAdmin ? "Granted" : "Revoked"} admin access for user $uid',
    );
  }
}
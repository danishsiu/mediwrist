import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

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
}
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

class AuditEntry {
  final String type; // AUTH | SYNC | ALERT | SYSTEM
  final String message;
  final int timestamp;

  AuditEntry({required this.type, required this.message, required this.timestamp});

  factory AuditEntry.fromMap(Map<dynamic, dynamic> map) {
    return AuditEntry(
      type: map['type'] ?? 'SYSTEM',
      message: map['message'] ?? '',
      timestamp: (map['timestamp'] as num?)?.toInt() ?? 0,
    );
  }
}

class AuditService {
  static const _databaseUrl =
      'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final DatabaseReference _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  ).ref();

  DatabaseReference get _auditRef => _db.child('audit_log');

  /// Writes a real audit event. Any authenticated user can write their
  /// own actions (per RTDB rules) — only admins can read the full log.
  Future<void> logEvent({required String type, required String message}) async {
    final email = _auth.currentUser?.email ?? 'unknown';
    try {
      await _auditRef.push().set({
        'type': type,
        'message': '$message ($email)',
        'timestamp': ServerValue.timestamp,
      });
    } catch (_) {
      // Audit logging failures should never block the action that
      // triggered them — fail silently.
    }
  }

  /// How long the audit log is kept. The `purgeOldAuditLogs` Cloud Function
  /// deletes older entries daily; the stream hides them in the meantime.
  static const retention = Duration(days: 7);

  /// Last 30 audit entries from the past week, newest first. Admin-only per RTDB rules.
  Stream<List<AuditEntry>> auditStream({DateTime? now}) {
    final since = (now ?? DateTime.now()).subtract(retention).millisecondsSinceEpoch;
    return _auditRef.orderByChild('timestamp').startAt(since).limitToLast(30).onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return <AuditEntry>[];
      final entries = data.values
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => AuditEntry.fromMap(m))
          .toList();
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return entries;
    });
  }
}
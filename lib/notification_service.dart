import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

// Must be a top-level function (not inside a class) — this is required
// by the firebase_messaging plugin so it can be called from a
// background isolate when the app isn't running.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // No UI work is possible here. This exists so Android/iOS know to
  // wake the app's background isolate to process the message (e.g.
  // for data-only payloads). Firebase shows the notification itself
  // for standard notification payloads without any code needed here.
  debugPrint('Background FCM message: ${message.messageId}');
}

class NotificationService {
  static const _databaseUrl =
      'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app';

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final DatabaseReference _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  ).ref();

  /// Call once after login (e.g. in HomeScreen.initState). Requests
  /// permission, saves the device's FCM token to Firebase so a Cloud
  /// Function can target this patient, and wires up foreground display.
  Future<void> initialize({required void Function(RemoteMessage message) onForegroundMessage}) async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint('Notification permission: ${settings.authorizationStatus}');

    await _saveTokenToFirebase();
    _messaging.onTokenRefresh.listen((_) => _saveTokenToFirebase());

    // Foreground messages don't show a system notification automatically
    // on their own — the app must display something itself (e.g. a
    // SnackBar or dialog). We hand the message back to the caller (the
    // HomeScreen) to decide how to show it, since that's where a
    // BuildContext/ScaffoldMessenger is available.
    FirebaseMessaging.onMessage.listen(onForegroundMessage);
  }

  Future<void> _saveTokenToFirebase() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _db.child('patients/$uid/fcm_token').set(token);
      }
    } catch (e) {
      debugPrint('Failed to save FCM token: $e');
    }
  }
}
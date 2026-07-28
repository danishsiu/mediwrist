import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'firebase_options.dart';

// Action IDs used on the fall-alert notification's buttons.
const String _kCallPatientActionId = 'call_patient_action';
const String _kImOkActionId = 'im_ok_action';
const String _kFallChannelId = 'fall_alerts';

// Same database URL used everywhere else in the app — kept here as a
// top-level constant so the background handlers (which can't rely on
// an instance of NotificationService existing yet) can use it too.
const String _kDatabaseUrl =
    'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app';

/// Ensures Firebase is initialized in whatever isolate this runs in.
/// Background notification-tap handlers and the FCM background handler
/// can both execute in a separate isolate with no prior Firebase setup,
/// so every entry point defensively re-initializes before touching
/// anything Firebase-related.
Future<void> _ensureFirebaseInitialized() async {
  if (Firebase.apps.isEmpty) {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
}

/// Handles a tap on one of the fall-alert notification's action buttons.
/// Must be a top-level function (not inside a class) and annotated with
/// vm:entry-point, since flutter_local_notifications may invoke this in
/// a background isolate when the app isn't in the foreground — this is
/// exactly what makes "Call Patient Now" work straight from the
/// notification shade without opening the app UI at all.
@pragma('vm:entry-point')
Future<void> notificationTapBackgroundHandler(NotificationResponse response) async {
  final payload = response.payload;
  if (payload == null) return;

  // Payload format: "uid|patientContactNumber"
  final parts = payload.split('|');
  if (parts.length != 2) return;
  final uid = parts[0];
  final patientNumber = parts[1];

  if (response.actionId == _kCallPatientActionId) {
    if (patientNumber.isNotEmpty) {
      try {
        await FlutterPhoneDirectCaller.callNumber(patientNumber);
      } catch (e) {
        debugPrint('Background call failed: $e');
      }
    }
  } else if (response.actionId == _kImOkActionId) {
    try {
      await _ensureFirebaseInitialized();
      final db = FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: _kDatabaseUrl,
      ).ref();
      await db.child('patients/$uid/current_vitals').update({
        'motionStatus': 'Normal',
        'deviceStatus': 'Safe',
      });
    } catch (e) {
      debugPrint('Background status reset failed: $e');
    }
  }
}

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
  static const _databaseUrl = _kDatabaseUrl;

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final DatabaseReference _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  ).ref();

  static final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  /// Call once after login (e.g. in HomeScreen.initState). Requests
  /// permission, saves the device's FCM token to Firebase so a Cloud
  /// Function can target this patient, wires up foreground FCM display,
  /// and sets up local notifications with actionable buttons.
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

    await _initLocalNotifications();
  }

  /// Sets up just the local-notifications plugin (channel + action button
  /// handlers), without FCM permission requests, token saving, or the
  /// notification permission prompt. Used by the background service
  /// isolate, which has no foreground Activity — calling
  /// requestNotificationsPermission() there crashes with a null-context
  /// error, since that call needs a visible Activity to show its dialog.
  /// The permission is already granted by the time the service starts,
  /// since it's requested during normal login in the main isolate.
  Future<void> initializeLocalNotificationsOnly() => _initLocalNotifications(requestPermission: false);

  Future<void> _initLocalNotifications({bool requestPermission = true}) async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: notificationTapBackgroundHandler,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackgroundHandler,
    );

    const channel = AndroidNotificationChannel(
      _kFallChannelId,
      'Fall Alerts',
      description: 'Critical fall-detection alerts requiring immediate attention',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    if (requestPermission) {
      // Android 13+ requires this runtime permission separately from
      // FCM's requestPermission() above. Only safe to call from the
      // main isolate, where a foreground Activity actually exists.
      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
  }

  /// Shows a system notification with working "Call Patient Now" and
  /// "I'm OK" buttons baked directly into it. Tapping either works
  /// straight from the notification shade or lock screen — no need to
  /// open the app UI at all. This fires as long as the app's process is
  /// alive (foreground or recently backgrounded); if Android has fully
  /// killed the app, nothing can trigger this without a server-side
  /// Cloud Function watching the database independently (not built here
  /// — deferred, since it requires Firebase's paid Blaze plan).
  Future<void> showFallAlertNotification({
    required String uid,
    required String patientName,
    required String patientNumber,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _kFallChannelId,
      'Fall Alerts',
      channelDescription: 'Critical fall-detection alerts requiring immediate attention',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.reminder,
      actions: [
        AndroidNotificationAction(
          _kCallPatientActionId,
          'Call Patient Now',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        AndroidNotificationAction(
          _kImOkActionId,
          'Mark Safe',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    const details = NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      id: 1001, // fixed ID — a new fall alert replaces any still-showing one
      title: 'Fall Detected — $patientName',
      body: 'Tap "Call Patient Now" to call immediately, or "Mark Safe" if this was a false alarm.',
      notificationDetails: details,
      payload: '$uid|$patientNumber',
    );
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
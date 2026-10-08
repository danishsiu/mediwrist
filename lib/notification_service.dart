import 'dart:io' show Platform;
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mediwrist_caller/mediwrist_caller.dart';
import 'firebase_options.dart';

// Action IDs used on the fall-alert notification's buttons.
const String _kCallPatientActionId = 'call_patient_action';
const String _kImOkActionId = 'im_ok_action';

/// The fall channel. Android fixes a channel's sound and vibration when it
/// is created, so each change is a new id: v2 brought the long buzz, v3
/// (2026-10-07) the emergency siren with it. functions/index.js sends to
/// the same id.
const String _kFallChannelId = 'fall_alerts_v3';
const List<String> _kLegacyFallChannelIds = ['fall_alerts', 'fall_alerts_v2'];

/// The fall siren, `res/raw/fall_alarm.ogg`: a two-tone hi-lo alarm made for
/// MediWrist, played at alarm volume with the long buzz. It lasts 15 seconds
/// so it sounds for the whole [kFallCountdown]; remake it if that changes.
/// Falls only; reading alerts keep the ordinary sound.
const _kFallSound = RawResourceAndroidNotificationSound('fall_alarm');

/// Out-of-range readings: an ordinary heads-up with the normal buzz.
const String _kVitalChannelId = 'vital_alerts';

/// How long the caregiver has to answer a fall before the patient is
/// called automatically (the owner's choice, 2026-10-07; was 30).
const Duration kFallCountdown = Duration(seconds: 15);

/// A long, unmistakable buzz for a fall: about eight seconds of pulses,
/// where an ordinary notification gives a fraction of a second.
final Int64List _kFallVibration = Int64List.fromList([0, 1500, 500, 1500, 500, 1500, 500, 2500]);

/// Tags that let a notification be replaced or cleared later. The server
/// posts its pushes under the `..._push` tags; once the app is watching
/// it clears those and shows its own, which carry the buttons.
const String _kFallTag = 'mediwrist_fall';
const String kFallPushTag = 'mediwrist_fall_push';
String vitalTag(String kind) => 'mediwrist_$kind';
String vitalPushTag(String kind) => 'mediwrist_${kind}_push';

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
/// exactly what makes "Call patient" work straight from the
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
    // The monitoring service owns the countdown, so it places the call and
    // stops the timer, and the patient is never rung twice. Without it
    // (it isn't running), call from here.
    try {
      if (Platform.isAndroid && await FlutterBackgroundService().isRunning()) {
        FlutterBackgroundService().invoke('fallCallNow');
      } else if (patientNumber.isNotEmpty) {
        await MediwristCaller.placeCall(patientNumber);
      }
    } catch (e) {
      debugPrint('Background call failed: $e');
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
  // Firebase has already shown the push itself. What this adds: a fall or
  // an out-of-range reading wakes the monitoring service if Android had
  // stopped it (a high-priority push is allowed to start it), so the
  // countdown and the automatic call still happen with the app closed.
  // If the service was already watching, its own notification (with the
  // buttons and the countdown) is up, and it clears the plain push, taking
  // care not to cut the fall siren short (see _CareWatch.onServerPush).
  debugPrint('Background FCM message: ${message.messageId}');
  final type = message.data['type'];
  if (!Platform.isAndroid || (type != 'fall' && type != 'vital')) return;
  try {
    final service = FlutterBackgroundService();
    if (await service.isRunning()) {
      final tag = type == 'fall' ? kFallPushTag : vitalPushTag(message.data['kind'] ?? '');
      service.invoke('serverPush', {'tag': tag});
    } else {
      await service.startService();
    }
  } catch (e) {
    debugPrint('Could not hand the push to the monitoring service: $e');
  }
}

/// Every alert notification the app shows, from any isolate: the main app,
/// the monitoring service, or a notification button's handler. Call
/// [ensureReady] first in each isolate.
abstract final class CareAlerts {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> ensureReady() => NotificationService()._initLocalNotifications(requestPermission: false);

  static AndroidNotificationDetails _fallDetails({
    required String body,
    DateTime? deadline,
    bool withActions = true,
    bool silent = false,
  }) => AndroidNotificationDetails(
    _kFallChannelId,
    'Fall alerts',
    channelDescription: 'Falls, with a siren, a long buzz and a countdown to calling the patient',
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.alarm,
    vibrationPattern: _kFallVibration,
    sound: _kFallSound,
    audioAttributesUsage: AudioAttributesUsage.alarm,
    silent: silent,
    tag: _kFallTag,
    styleInformation: BigTextStyleInformation(body),
    // While it counts down it can't be swiped away by accident.
    ongoing: deadline != null,
    autoCancel: deadline == null,
    when: deadline?.millisecondsSinceEpoch,
    showWhen: deadline != null,
    usesChronometer: deadline != null,
    chronometerCountDown: deadline != null,
    actions: withActions
        ? const [
            AndroidNotificationAction(_kCallPatientActionId, 'Call patient', cancelNotification: false),
            AndroidNotificationAction(_kImOkActionId, 'Mark as safe', cancelNotification: true),
          ]
        : null,
  );

  /// A fall, counting down to [deadline], when the patient is called.
  static Future<void> showFall({
    required String uid,
    required String patientName,
    required String patientNumber,
    required DateTime deadline,
  }) async {
    // The timer beside the title counts down; the words don't repeat it.
    const body = 'MediWrist will call the patient when the timer runs out. Tap “Call patient” to call now, or “Mark as safe” if this was a false alarm.';
    await _plugin.show(
      id: 0,
      title: 'Fall Detected: $patientName',
      body: body,
      notificationDetails: NotificationDetails(android: _fallDetails(body: body, deadline: deadline)),
      payload: '$uid|$patientNumber',
    );
  }

  /// The countdown ran out or the caregiver tapped Call: what happened.
  static Future<void> showFallCalled({
    required String uid,
    required String patientName,
    required String patientNumber,
    required bool placed,
  }) async {
    final body = placed
        ? 'MediWrist is calling the patient. Tap “Mark as safe” once they’re okay.'
        : patientNumber.isEmpty
        ? 'No patient phone number is saved, so MediWrist couldn’t call. Add one in Profile.'
        : 'MediWrist couldn’t place the call. Allow phone calls for MediWrist in Settings.';
    // An update would start the siren over, and Android stops a sound early
    // only when its notification is removed. So once the call is going out,
    // the alert comes down and this note goes up silently: the siren never
    // plays over the call. If no call was made, the siren sounds again.
    if (placed) {
      await _plugin.cancel(id: 0, tag: _kFallTag);
      await _plugin.cancel(id: 0, tag: kFallPushTag);
    }
    await _plugin.show(
      id: 0,
      title: placed ? 'Calling $patientName' : 'Fall Detected: $patientName',
      body: body,
      notificationDetails: NotificationDetails(android: _fallDetails(body: body, silent: placed)),
      payload: '$uid|$patientNumber',
    );
  }

  /// The fall is over (marked safe, or cleared elsewhere).
  static Future<void> clearFall() async {
    await _plugin.cancel(id: 0, tag: _kFallTag);
    await _plugin.cancel(id: 0, tag: kFallPushTag);
  }

  /// A reading out of range: the ordinary buzz, no countdown.
  static Future<void> showVital({
    required String kind,
    required String title,
    required String body,
    bool silent = false,
  }) async {
    await _plugin.cancel(id: 0, tag: vitalPushTag(kind));
    await _plugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _kVitalChannelId,
          'Reading alerts',
          channelDescription: 'Heart rate or blood oxygen outside the safe range',
          importance: Importance.high,
          priority: Priority.high,
          silent: silent,
          tag: vitalTag(kind),
          styleInformation: BigTextStyleInformation(body),
        ),
      ),
    );
  }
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
    // The status bar draws a small icon as a silhouette, so it gets the
    // logo's shape alone rather than the full-colour launcher square.
    const androidInit = AndroidInitializationSettings('@drawable/ic_stat_mediwrist');
    const initSettings = InitializationSettings(android: androidInit);

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: notificationTapBackgroundHandler,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackgroundHandler,
    );

    final android = _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _kFallChannelId,
        'Fall alerts',
        description: 'Falls, with a siren, a long buzz and a countdown to calling the patient',
        importance: Importance.max,
        playSound: true,
        sound: _kFallSound,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
        vibrationPattern: _kFallVibration,
      ),
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _kVitalChannelId,
        'Reading alerts',
        description: 'Heart rate or blood oxygen outside the safe range',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    // Earlier fall channels (the short buzz, then the buzz without the
    // siren) are replaced above.
    for (final id in _kLegacyFallChannelIds) {
      await android?.deleteNotificationChannel(channelId: id);
    }

    if (requestPermission) {
      // Android 13+ requires this runtime permission separately from
      // FCM's requestPermission() above. Only safe to call from the
      // main isolate, where a foreground Activity actually exists.
      await _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
  }

  /// The fall notification from the open app, for when the monitoring
  /// service isn't running (it normally shows its own). Same buttons and
  /// countdown as the service's.
  Future<void> showFallAlertNotification({
    required String uid,
    required String patientName,
    required String patientNumber,
  }) => CareAlerts.showFall(
    uid: uid,
    patientName: patientName,
    patientNumber: patientNumber,
    deadline: DateTime.now().add(kFallCountdown),
  );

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
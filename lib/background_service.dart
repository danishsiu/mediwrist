import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_background_service_android/flutter_background_service_android.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const String _kServiceChannelId = 'mediwrist_monitoring_v2';

/// Sets up (but does not yet start) the persistent background service.
/// Call once, early — e.g. right after login in HomeScreen.initState.
///
/// This service does NOT independently watch Firebase or show the fall
/// alert notification itself — flutter_local_notifications cannot run
/// inside this plugin's background isolate (it throws at runtime if you
/// try). Its only real job is showing a permanent low-priority
/// notification, which tells Android not to Doze-throttle this app's
/// process. The actual fall-detection listener in HomeScreen (main
/// isolate) keeps running and firing the real notification as normal —
/// this service just buys it more time to stay alive in the background.
Future<void> initializeBackgroundService() async {
  // The background service plugin expects this channel to already
  // exist with valid properties before it tries to post to it — on
  // some Android skins it won't reliably self-create a working one,
  // causing a "Bad notification for startForeground" crash. Creating
  // it explicitly here (main isolate, safe for flutter_local_notifications)
  // avoids that.
  final localNotifications = FlutterLocalNotificationsPlugin();
  const channel = AndroidNotificationChannel(
    _kServiceChannelId,
    'MediWrist Monitoring',
    description: 'Keeps fall detection responsive while the app is backgrounded',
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
      // Defaults to true in the plugin, which wires up its native
      // BootReceiver to restart this service directly from BOOT_COMPLETED /
      // MY_PACKAGE_REPLACED. Android 14+ forbids starting a dataSync-type
      // foreground service from that restricted broadcast context and
      // throws ForegroundServiceStartNotAllowedException, which crashes the
      // whole app before any Activity shows. This service only exists to
      // reduce Doze throttling while the app is already foregrounded —
      // real fall detection when the app is fully dead is the server-side
      // notifyOnFallDetected Cloud Function — so there's no need for it to
      // resurrect itself from a boot-style broadcast.
      autoStartOnBoot: false,
      isForegroundMode: true,
      notificationChannelId: _kServiceChannelId,
      initialNotificationTitle: 'MediWrist Monitoring',
      initialNotificationContent: 'Watching for fall alerts in the background',
      foregroundServiceTypes: [AndroidForegroundType.dataSync],
    ),
    iosConfiguration: IosConfiguration(
      autoStart: false,
      onForeground: _onServiceStart,
      onBackground: _onIosBackground,
    ),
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

@pragma('vm:entry-point')
Future<bool> _onIosBackground(ServiceInstance service) async {
  // Genuine background execution on iOS is far more restricted than
  // Android and isn't the target platform for MediWrist's wristband
  // pairing — this stub exists only so iOS builds compile cleanly.
  return true;
}

/// Runs in a separate background isolate. Deliberately minimal — its
/// only job is to call setAsForegroundService() and stay alive, which
/// is what actually protects the app's main process from being
/// Doze-throttled. It does not touch Firebase or local notifications.
@pragma('vm:entry-point')
void _onServiceStart(ServiceInstance service) async {
  if (service is AndroidServiceInstance) {
    service.setAsForegroundService();
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  debugPrint('MediWrist: background keep-alive service started');
}
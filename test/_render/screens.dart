// Development-only: the screens the render harness draws.
import 'package:flutter/material.dart';
import 'package:mediwrist/device_link.dart';
import 'package:mediwrist/auth_screen.dart';
import 'package:mediwrist/email_verification_screen.dart';
import 'package:mediwrist/caregiver/alerts_view.dart';
import 'package:mediwrist/caregiver/device_view.dart';
import 'package:mediwrist/caregiver/fall_countdown_dialog.dart';
import 'package:mediwrist/caregiver/monitor_view.dart';
import 'package:mediwrist/caregiver/profile_body.dart';
import 'package:mediwrist/caregiver/trends_view.dart';
import 'package:mediwrist/theme_controller.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';
import 'package:mediwrist/vitals_service.dart';

typedef Render = Widget Function(bool dark, double textScale);

Widget app(AppPalette p, double textScale, Widget home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildMediWristTheme(p),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      textScaler: TextScaler.linear(textScale),
      platformBrightness: p.brightness,
      disableAnimations: true,
    ),
    child: child!,
  ),
  home: home,
);

final now = DateTime(2026, 9, 24, 9, 36).millisecondsSinceEpoch;

Widget shell(AppPalette p, double s, Widget body, {int tab = 0, bool alertLit = false, String title = 'Live Vitals'}) => app(
  p,
  s,
  Scaffold(
    backgroundColor: p.body,
    appBar: MwTopBar(
      palette: p,
      title: title,
      fall: alertLit && tab != 0 && tab != 2,
      onOpenProfile: () {},
      onLogout: () {},
    ),
    body: MwTabSwitcher(index: tab, child: body),
    bottomNavigationBar: MwNavigationBar(palette: p, selectedIndex: tab, onSelected: (_) {}, alertLit: alertLit),
  ),
);

Widget monitor(AppPalette p, CurrentVitals v, {bool stale = false, DeviceLink link = DeviceLink.connected}) => MonitorView(
  palette: p,
  vitals: v,
  thresholds: VitalThresholds(),
  stale: stale,
  link: link,
  lastUpdated: '9:36 AM',
  contacting: false,
  resetting: false,
  onCallPatient: () {},
  onMarkSafe: () {},
  onOpenTrend: (_) {},
);

final history = [
  for (var i = 0; i < 50; i++)
    VitalsHistoryPoint(
      heartRate: i == 31 ? 131 : 68 + (i * 7) % 23,
      spo2: i == 40 ? 90 : 95 + (i * 3) % 5,
      timestamp: now - (49 - i) * 60 * 1000,
    ),
];

final week = [
  for (var i = 0; i < 56; i++)
    VitalsHistoryPoint(
      heartRate: i == 20 ? 128 : 70 + (i * 5) % 19,
      spo2: 94 + (i * 3) % 5,
      timestamp: now - (55 - i) * 3 * 60 * 60 * 1000,
    ),
];

final alerts = [
  AlertEntry(
    id: 'a1',
    title: 'Abnormal Heart Rate Detected',
    message: 'Heart rate reading of 131 BPM is outside the configured safe range (50-120 BPM).',
    type: 'warning',
    timestamp: now - 5 * 60 * 1000,
    resolved: false,
  ),
  AlertEntry(
    id: 'a3',
    title: 'Low Blood Oxygen Detected',
    message: 'SpO2 reading of 89% is below the configured safe minimum (92%).',
    type: 'warning',
    timestamp: now - 40 * 60 * 1000,
    resolved: false,
  ),
  AlertEntry(
    id: 'a2',
    title: 'Fall detected',
    message: 'A fall was detected by the wristband.',
    type: 'critical',
    timestamp: now - 26 * 60 * 60 * 1000,
    resolved: true,
  ),
  AlertEntry(
    id: 'a4',
    title: 'Abnormal Heart Rate Detected',
    message: 'Heart rate reading of 44 BPM is outside the configured safe range (50-120 BPM).',
    type: 'warning',
    timestamp: now - 50 * 60 * 60 * 1000,
    resolved: true,
  ),
];

AlertsView alertsView(AppPalette p, List<AlertEntry> list, {bool danger = false}) => AlertsView(
  palette: p,
  alerts: list,
  loading: false,
  isDanger: danger,
  contacting: false,
  resetting: false,
  onCallPatient: () {},
  onMarkSafe: () {},
  onAcknowledge: (_) {},
  onAcknowledgeAll: (_) {},
  onClearAcknowledged: () {},
);

TextEditingController c(String text) => TextEditingController(text: text);

AppPalette palette(bool dark, [String id = AppPalettes.defaultHueId]) => AppPalettes.resolve(id, isDark: dark);

Map<String, Render> renderScreens() => {
  'signin': (dark, s) => app(palette(dark), s, const AuthScreen()),
  'verify': (dark, s) => app(
    palette(dark),
    s,
    EmailVerificationView(
      palette: palette(dark),
      email: 'caregiver.account@example.com',
      checking: false,
      resending: false,
      resendCooldown: 24,
      onCheck: () {},
      onResend: () {},
      onSignOut: () {},
    ),
  ),
  'vitals-clear': (dark, s) =>
      shell(palette(dark), s, monitor(palette(dark), CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: now))),
  'vitals-check': (dark, s) =>
      shell(palette(dark), s, monitor(palette(dark), CurrentVitals(heartRate: 131, spo2: 96, lastUpdated: now))),
  'vitals-waiting': (dark, s) => shell(palette(dark), s, monitor(palette(dark), CurrentVitals())),
  'vitals-stale': (dark, s) => shell(
    palette(dark),
    s,
    monitor(palette(dark), CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: now), stale: true, link: DeviceLink.silent),
  ),
  'vitals-fall': (dark, s) => shell(
    palette(dark),
    s,
    monitor(palette(dark), CurrentVitals(heartRate: 112, spo2: 96, deviceStatus: 'Danger', motionStatus: 'Fall Detected')),
    alertLit: true,
  ),
  'trends-heart': (dark, s) => shell(
    palette(dark),
    s,
    TrendsView(palette: palette(dark), points: history, loading: false, thresholds: VitalThresholds(), metric: 0, onMetricChanged: (_) {}, onWindowChanged: (_) {}),
    tab: 1,
    title: 'Trends',
  ),
  'trends-week': (dark, s) => shell(
    palette(dark),
    s,
    TrendsView(palette: palette(dark), points: week, loading: false, thresholds: VitalThresholds(), metric: 0, onMetricChanged: (_) {}, window: TrendWindow.week, onWindowChanged: (_) {}),
    tab: 1,
    title: 'Trends',
  ),
  'trends-oxygen': (dark, s) => shell(
    palette(dark),
    s,
    TrendsView(palette: palette(dark), points: history, loading: false, thresholds: VitalThresholds(), metric: 1, onMetricChanged: (_) {}),
    tab: 1,
    title: 'Trends',
  ),
  'trends-loading': (dark, s) => shell(
    palette(dark),
    s,
    TrendsView(palette: palette(dark), points: const [], loading: true, thresholds: VitalThresholds(), metric: 0, onMetricChanged: (_) {}),
    tab: 1,
    title: 'Trends',
  ),
  'alerts-list': (dark, s) => shell(palette(dark), s, alertsView(palette(dark), alerts), tab: 2, title: 'Alerts'),
  'alerts-fall': (dark, s) =>
      shell(palette(dark), s, alertsView(palette(dark), alerts, danger: true), tab: 2, title: 'Alerts', alertLit: true),
  'alerts-empty': (dark, s) => shell(palette(dark), s, alertsView(palette(dark), const []), tab: 2, title: 'Alerts'),
  'alerts-handled': (dark, s) => shell(
    palette(dark),
    s,
    alertsView(palette(dark), [for (final a in alerts) if (a.resolved) a]),
    tab: 2,
    title: 'Alerts',
  ),
  'device-healthy': (dark, s) => shell(
    palette(dark),
    s,
    DeviceView(
      palette: palette(dark),
      device: DeviceHealth(batteryPercent: 84, signalStrength: 'Excellent', connected: true, lastSync: now),
      loading: false,
      syncing: false,
      onRequestSync: () async {},
    ),
    tab: 3,
    title: 'Device',
  ),
  'device-low': (dark, s) => shell(
    palette(dark),
    s,
    DeviceView(
      palette: palette(dark),
      device: DeviceHealth(batteryPercent: 12, signalStrength: 'Poor', connected: false),
      loading: false,
      syncing: true,
      onRequestSync: () async {},
    ),
    tab: 3,
    title: 'Device',
    alertLit: true,
  ),
  'device-waiting': (dark, s) => shell(
    palette(dark),
    s,
    DeviceView(palette: palette(dark), device: DeviceHealth(), loading: false, syncing: false, onRequestSync: () async {}),
    tab: 3,
    title: 'Device',
  ),
  for (final editing in [false, true])
    'profile-${editing ? 'editing' : 'reading'}': (dark, s) => shell(
      palette(dark),
      s,
      ProfileBody(
        palette: palette(dark),
        email: 'caregiver.account@example.com',
        nameController: c('Siti Aminah binti Abdullah'),
        ageController: c('78'),
        contactController: c('+60 12-345 6789'),
        emergencyNameController: c('Nurul Huda binti Ahmad'),
        emergencyContactController: c('+60 13-987 6543'),
        editing: editing,
        saving: false,
        onToggleEditing: () {},
        onSave: () {},
        selectedHueId: AppPalettes.defaultHueId,
        brightnessMode: AppBrightnessMode.system,
        onHueSelected: (_) {},
        onBrightnessSelected: (_) {},
        shareDataWithAdmin: true,
        requireLoginOnOpen: false,
        onShareChanged: (_) {},
        onRequireLoginChanged: (_) {},
        onChangePassword: () {},
        onLogout: () {},
        onDeleteAccount: () {},
        onChangePhoto: () {},
        onCopyPhone: (_) {},
        // As ProfileScreen wires it, so the Alert Ranges window shows.
        thresholds: VitalThresholds(),
        onThresholdsChanged: (_) {},
        onThresholdsReset: () {},
        // And the Fall Detection window, as ProfileScreen wires it.
        fallImpact: 250,
        onFallImpactApply: (_) async {},
      ),
      tab: 4,
      title: 'Profile',
    ),
  'countdown': (dark, s) => app(
    palette(dark),
    s,
    Scaffold(
      backgroundColor: palette(dark).body,
      body: Stack(
        children: [
          ModalBarrier(color: Colors.black.withValues(alpha: 0.54)),
          FallCountdownDialog(
            palette: palette(dark),
            seconds: 15,
            onExpire: () async {},
            onCancel: () async {},
            onCallNow: () async {},
          ),
        ],
      ),
    ),
  ),
  for (final id in ['indigo', 'teal', 'rose'])
    'theme-$id': (dark, s) =>
        shell(palette(dark, id), s, monitor(palette(dark, id), CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: now))),
  'holding': (dark, s) => app(palette(dark), s, MwHoldingScreen(palette: palette(dark))),
};

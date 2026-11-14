// Development-only: renders the screens the FYP report's figures show, at
// 3x, into $OUT (default .impeccable/review/report). Run:
//   flutter test test/_render/report_render_test.dart --dart-define=OUT=<dir>
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/Admin%20section/admin_kit.dart';
import 'package:mediwrist/Admin%20section/admin_theme.dart';
import 'package:mediwrist/Admin%20section/call_light/care_theme.dart';
import 'package:mediwrist/Admin%20section/call_light/theme_palette.dart' as cl;
import 'package:mediwrist/Admin%20section/device_fleet.dart';
import 'package:mediwrist/Admin%20section/system_audit.dart';
import 'package:mediwrist/Admin%20section/system_overview.dart';
import 'package:mediwrist/Admin%20section/users_links.dart';
import 'package:mediwrist/admin_service.dart';
import 'package:mediwrist/audit_service.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';
import 'package:mediwrist/vitals_service.dart';
import 'screens.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.impeccable/review/report');
const _ratio = 3.0;

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> paths) async {
    final loader = FontLoader(name);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  final sdk = '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/Development/flutter'}/bin/cache/artifacts/material_fonts';
  await family('Rubik', [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/Rubik-$w.ttf']);
  await family('PublicSans', [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/PublicSans-$w.ttf']);
  await family('MaterialIcons', ['$sdk/materialicons-regular.otf']);
  await family('Roboto', ['$sdk/roboto-medium.ttf', '$sdk/roboto-regular.ttf']);
}

final _adminNow = DateTime(2026, 9, 24, 9, 15).millisecondsSinceEpoch;

final _patients = [
  PatientSummary(
    uid: 'Xq3fK9rTzP0aLm2vB7nW',
    name: 'Siti Aminah binti Abdullah',
    contactNumber: '+60 12-345 6789',
    batteryPercent: 82,
    deviceConnected: true,
    deviceStatus: 'Danger',
    unresolvedAlertCount: 2,
  ),
  PatientSummary(uid: 'Lk82hGf0QwErTy', name: 'Tan Boon Keat', batteryPercent: 14, deviceConnected: true, unresolvedAlertCount: 1),
  PatientSummary(uid: 'Zp0mNb7VcXa'),
];

final _audit = [
  AuditEntry(type: 'ALERT', message: 'Fall alert sent to caregiver for Siti Aminah binti Abdullah', timestamp: _adminNow - 4 * 60 * 1000),
  AuditEntry(type: 'SYSTEM', message: 'Global alert thresholds updated: HR 50-120 bpm, SpO2 92%', timestamp: _adminNow - 26 * 60 * 60 * 1000),
  AuditEntry(type: 'AUTH', message: 'User signed in with Google', timestamp: _adminNow - 3 * 24 * 60 * 60 * 1000),
];

Widget _admin(bool dark, Widget Function(cl.AppPalette) page, int index) {
  final p = dark ? AdminPalettes.dark : AdminPalettes.light;
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildCareTheme(p),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(platformBrightness: p.brightness, disableAnimations: true),
      child: child!,
    ),
    home: AdminShell(
      palette: p,
      index: index,
      onSelected: (_) {},
      adminEmail: 'ward.admin@mediwrist-clinic.example',
      onLogout: () {},
      onToggleAppearance: (_) {},
      child: page(p),
    ),
  );
}

TextEditingController _c(String text) => TextEditingController(text: text);

Widget _overview(bool dark, List<PatientSummary> patients) =>
    _admin(dark, (p) => OverviewView(palette: p, patients: patients, databaseConnected: true), 0);
Widget _fleet(bool dark) => _admin(dark, (p) => DeviceFleetView(palette: p, patients: _patients, onUnlink: (_) {}), 1);
Widget _users(bool dark) => _admin(
  dark,
  (p) => UsersLinksView(
    palette: p,
    patients: _patients,
    admins: {_patients.first.uid: true},
    currentUid: _patients.first.uid,
    uidController: _c(''),
    granting: false,
    onGrantByUid: () {},
    onToggleAdmin: (_, _) {},
  ),
  2,
);
Widget _system(bool dark) => _admin(
  dark,
  (p) => SystemAuditView(
    palette: p,
    thresholdsLoaded: true,
    minHrController: _c('50'),
    maxHrController: _c('120'),
    minSpo2Controller: _c('92'),
    saving: false,
    onSave: () {},
    searchController: _c(''),
    query: '',
    onQueryChanged: (_) {},
    onClearQuery: () {},
    entries: _audit,
  ),
  3,
);

Widget _caregiver(String key, bool dark) => renderScreens()[key]!(dark, 1.0);

Widget _theme(String id, bool dark) =>
    shell(palette(dark, id), 1.0, monitor(palette(dark, id), CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: now)));

void main() {
  setUpAll(_loadFonts);

  final phone = Size(360, 800);
  final desktop = Size(1280, 800);
  final shots = <String, (Size, Widget Function())>{
    'signin': (phone, () => _caregiver('signin', false)),
    'verify': (phone, () => _caregiver('verify', false)),
    'holding': (phone, () => _caregiver('holding', false)),
    'vitals-clear': (phone, () => _caregiver('vitals-clear', false)),
    'vitals-check': (phone, () => _caregiver('vitals-check', false)),
    'vitals-fall': (phone, () => _caregiver('vitals-fall', false)),
    'countdown': (phone, () => _caregiver('countdown', false)),
    'alerts-list': (phone, () => _caregiver('alerts-list', false)),
    'alerts-handled': (phone, () => _caregiver('alerts-handled', false)),
    'trends-heart': (phone, () => _caregiver('trends-heart', false)),
    'trends-week': (phone, () => _caregiver('trends-week', false)),
    'trends-oxygen': (phone, () => _caregiver('trends-oxygen', false)),
    'device-healthy': (phone, () => _caregiver('device-healthy', false)),
    'profile-reading': (phone, () => _caregiver('profile-reading', false)),
    'profile-editing': (phone, () => _caregiver('profile-editing', false)),
    'profile-settings': (phone, () => _caregiver('profile-reading', false)),
    'theme-teal-light': (phone, () => _theme('teal', false)),
    'theme-graphite-light': (phone, () => _theme('graphite', false)),
    'theme-indigo-dark': (phone, () => _theme('indigo', true)),
    'theme-rose-dark': (phone, () => _theme('rose', true)),
    'admin-overview-fall': (phone, () => _overview(false, _patients)),
    'admin-overview-clear': (phone, () => _overview(false, [_patients.last])),
    'admin-overview-dark': (phone, () => _overview(true, [_patients.last])),
    'admin-fleet': (phone, () => _fleet(false)),
    'admin-users': (phone, () => _users(false)),
    'admin-system': (phone, () => _system(false)),
    'admin-desktop-overview': (desktop, () => _overview(false, _patients)),
    'admin-desktop-system-dark': (desktop, () => _system(true)),
  };

  for (final shot in shots.entries) {
    testWidgets('report ${shot.key}', (tester) async {
      final key = GlobalKey();
      final (size, build) = shot.value;
      tester.view.physicalSize = size * _ratio;
      tester.view.devicePixelRatio = _ratio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(RepaintBoundary(key: key, child: build()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(seconds: 3));
      if (shot.key == 'profile-settings') {
        // Alert Ranges and Fall Detection sit below the fold.
        await tester.ensureVisible(find.byKey(const ValueKey('fallDetection')));
        await tester.pump(const Duration(seconds: 1));
      }
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: _ratio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(_out).createSync(recursive: true);
        File('$_out/${shot.key}.png').writeAsBytesSync(data!.buffer.asUint8List());
      });
    });
  }
}

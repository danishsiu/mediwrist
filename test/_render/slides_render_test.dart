// Development-only: renders the dark Teal screens the presentation slides
// show, at 3x, into $OUT (default .impeccable/review/slides). Run:
//   flutter test test/_render/slides_render_test.dart --dart-define=OUT=<dir>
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

const _out = String.fromEnvironment('OUT', defaultValue: '.impeccable/review/slides');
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
    for (final key in [
      'signin',
      'vitals-clear',
      'vitals-check',
      'vitals-fall',
      'countdown',
      'alerts-list',
      'trends-heart',
      'device-healthy',
      'profile-reading',
    ])
      'dark-$key': (phone, () => _caregiver(key, true)),
    'dark-admin-fleet': (phone, () => _fleet(true)),
    'dark-admin-desktop-overview': (desktop, () => _overview(true, _patients)),
  };

  for (final shot in shots.entries) {
    testWidgets('slides ${shot.key}', (tester) async {
      final key = GlobalKey();
      final (size, build) = shot.value;
      tester.view.physicalSize = size * _ratio;
      tester.view.devicePixelRatio = _ratio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(RepaintBoundary(key: key, child: build()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(seconds: 3));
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

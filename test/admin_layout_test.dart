import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/Admin%20section/admin_kit.dart';
import 'package:mediwrist/Admin%20section/admin_theme.dart';
import 'package:mediwrist/Admin%20section/device_fleet.dart';
import 'package:mediwrist/Admin%20section/system_audit.dart';
import 'package:mediwrist/Admin%20section/system_overview.dart';
import 'package:mediwrist/Admin%20section/users_links.dart';
import 'package:mediwrist/admin_service.dart';
import 'package:mediwrist/audit_service.dart';
import 'package:mediwrist/mediwrist_logo.dart';
import 'package:mediwrist/Admin%20section/call_light/care_theme.dart';
import 'package:mediwrist/Admin%20section/call_light/theme_palette.dart';

/// The admin console on the same phones and font sizes as the caregiver
/// matrix, plus a desktop window for the sidebar layout. Staff open the
/// console on whatever they have to hand, so no page may overflow on any.
const _screensUnderTest = {
  'small 320dp': Size(320, 640),
  'typical 360dp': Size(360, 780),
  'large 412dp': Size(412, 915),
  'desktop': Size(1280, 800),
};
const _textScales = [1.0, 1.3, 2.0];

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }

  // Real metrics: the default test font would hide (or invent) overflows.
  await family('AtkinsonHyperlegibleNext', [
    'AtkinsonHyperlegibleNext-Regular',
    'AtkinsonHyperlegibleNext-Medium',
    'AtkinsonHyperlegibleNext-SemiBold',
    'AtkinsonHyperlegibleNext-Bold',
    'AtkinsonHyperlegibleNext-ExtraBold',
  ]);
  await family('AtkinsonHyperlegibleMono', [
    'AtkinsonHyperlegibleMono-Regular',
    'AtkinsonHyperlegibleMono-Medium',
    'AtkinsonHyperlegibleMono-SemiBold',
    'AtkinsonHyperlegibleMono-Bold',
  ]);
}

final _now = DateTime(2026, 9, 24, 9, 15).millisecondsSinceEpoch;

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
  AuditEntry(type: 'ALERT', message: 'Fall alert sent to caregiver for Siti Aminah binti Abdullah', timestamp: _now - 4 * 60 * 1000),
  AuditEntry(type: 'SYSTEM', message: 'Global alert thresholds updated: HR 50-120 bpm, SpO2 92%', timestamp: _now - 26 * 60 * 60 * 1000),
  AuditEntry(type: 'AUTH', message: 'User signed in with Google', timestamp: _now - 3 * 24 * 60 * 60 * 1000),
];

TextEditingController _c(String text) => TextEditingController(text: text);

void _noop() {}

Widget _shell(AppPalette p, Widget child, {int index = 0}) => AdminShell(
  palette: p,
  index: index,
  onSelected: (_) {},
  adminEmail: 'ward.admin@mediwrist-clinic.example',
  onLogout: _noop,
  onToggleAppearance: (_) {},
  child: child,
);

Map<String, Widget Function(AppPalette)> _screens() {
  Widget overview(AppPalette p, {List<PatientSummary>? patients, String? error, bool? connected}) =>
      _shell(p, OverviewView(palette: p, patients: patients, error: error, databaseConnected: connected));
  Widget fleet(AppPalette p, {List<PatientSummary>? patients, String? error}) =>
      _shell(p, DeviceFleetView(palette: p, patients: patients, error: error, onUnlink: (_) {}), index: 1);
  Widget users(AppPalette p, {List<PatientSummary>? patients, bool granting = false}) => _shell(
    p,
    UsersLinksView(
      palette: p,
      patients: patients,
      admins: {_patients.first.uid: true},
      currentUid: _patients.first.uid,
      uidController: _c(''),
      granting: granting,
      onGrantByUid: _noop,
      onToggleAdmin: (_, _) {},
    ),
    index: 2,
  );
  Widget audit(AppPalette p, {List<AuditEntry>? entries, String query = '', bool saving = false}) => _shell(
    p,
    SystemAuditView(
      palette: p,
      thresholdsLoaded: true,
      minHrController: _c('50'),
      maxHrController: _c('120'),
      minSpo2Controller: _c('92'),
      saving: saving,
      onSave: _noop,
      searchController: _c(query),
      query: query,
      onQueryChanged: (_) {},
      onClearQuery: _noop,
      entries: entries,
    ),
    index: 3,
  );

  return {
    'overview: loading': (p) => overview(p),
    'overview: a fall and open alerts': (p) => overview(p, patients: _patients, connected: true),
    'overview: all clear': (p) => overview(p, patients: [_patients.last], connected: true),
    'overview: no patients, reconnecting': (p) => overview(p, patients: const [], connected: false),
    'overview: failed to load': (p) => overview(p, error: 'Couldn’t load patients. Check the connection and try again.'),
    'device fleet: loading': (p) => fleet(p),
    'device fleet: wristbands': (p) => fleet(p, patients: _patients),
    'device fleet: empty': (p) => fleet(p, patients: const []),
    'users: people': (p) => users(p, patients: _patients),
    'users: granting': (p) => users(p, patients: _patients, granting: true),
    'users: empty': (p) => users(p, patients: const []),
    'system: log': (p) => audit(p, entries: _audit),
    'system: saving, search with no match': (p) => audit(p, entries: _audit, query: 'unpair', saving: true),
    'system: log loading': (p) => audit(p),
  };
}

Widget _app(AppPalette p, double textScale, Widget Function(AppPalette) screen) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildCareTheme(p),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        platformBrightness: p.brightness,
        disableAnimations: true,
      ),
      child: child!,
    ),
    home: Builder(builder: (context) => screen(p)),
  );
}

void main() {
  setUpAll(_loadFonts);

  final palettes = [AdminPalettes.light, AdminPalettes.dark];

  for (final entry in _screens().entries) {
    testWidgets('${entry.key}: no overflow on any screen or font size', (tester) async {
      addTearDown(tester.view.reset);
      for (final screen in _screensUnderTest.entries) {
        tester.view.physicalSize = screen.value;
        tester.view.devicePixelRatio = 1.0;
        for (final scale in _textScales) {
          for (final p in palettes) {
            await tester.pumpWidget(_app(p, scale, entry.value));
            await tester.pump(const Duration(milliseconds: 600));
            final error = tester.takeException();
            expect(
              error,
              isNull,
              reason: '${entry.key} on ${screen.key} at ${scale}x text, ${p.isDark ? 'dark' : 'light'}: $error',
            );
          }
        }
      }
    });
  }

  group('shell', () {
    Future<void> pumpAt(
      WidgetTester tester,
      Size size, {
      int index = 0,
      AppPalette? palette,
      ValueChanged<Offset>? onToggleAppearance,
      ValueChanged<int>? onSelected,
      VoidCallback? onLogout,
      bool reduceMotion = false,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final p = palette ?? AdminPalettes.light;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildCareTheme(p),
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion), child: child!),
          home: AdminShell(
            palette: p,
            index: index,
            onSelected: onSelected ?? (_) {},
            adminEmail: 'ward.admin@mediwrist-clinic.example',
            onLogout: onLogout ?? _noop,
            onToggleAppearance: onToggleAppearance ?? (_) {},
            child: const SizedBox.expand(),
          ),
        ),
      );
    }

    Finder title(String text) => find.descendant(of: find.byType(AdminPageTitle), matching: find.text(text));

    testWidgets('on a phone every destination is labelled and reachable', (tester) async {
      int? selected;
      await pumpAt(tester, const Size(360, 780), onSelected: (i) => selected = i);
      for (final d in adminDestinations) {
        expect(find.text(d.shortLabel), findsWidgets);
      }
      await tester.tap(find.text('System'));
      expect(selected, 3);
    });

    testWidgets('on a phone the top bar logs out', (tester) async {
      var loggedOut = false;
      await pumpAt(tester, const Size(360, 780), onLogout: () => loggedOut = true);
      await tester.tap(find.byTooltip('Log out'));
      expect(loggedOut, isTrue);
    });

    testWidgets('on a desktop the sidebar names the account and logs out', (tester) async {
      var loggedOut = false;
      int? selected;
      await pumpAt(tester, const Size(1280, 800), onSelected: (i) => selected = i, onLogout: () => loggedOut = true);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('ward.admin@mediwrist-clinic.example'), findsOneWidget);
      for (final d in adminDestinations) {
        expect(find.text(d.label), findsWidgets);
      }
      await tester.tap(find.text('Users & Links'));
      expect(selected, 2);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Log out'));
      expect(loggedOut, isTrue);
    });

    testWidgets('the logo is the bundled MediWrist artwork, never the old missing JPEG', (tester) async {
      await pumpAt(tester, const Size(360, 780));
      expect(find.byType(MediWristLogo), findsOneWidget);
      final images = tester.widgetList<Image>(find.byType(Image));
      for (final image in images) {
        expect((image.image as AssetImage).assetName, MediWristLogo.asset);
      }
      expect(find.bySemanticsLabel('MediWrist'), findsOneWidget);
    });

    for (final size in const [Size(360, 780), Size(1280, 800)]) {
      testWidgets('appearance at ${size.width.toInt()}dp: one press switches, with no menu in between', (tester) async {
        var presses = 0;
        Offset? origin;
        await pumpAt(
          tester,
          size,
          onToggleAppearance: (at) {
            presses++;
            origin = at;
          },
        );
        final button = tester.getCenter(find.byTooltip('Switch to dark mode'));
        await tester.tap(find.byTooltip('Switch to dark mode'));
        await tester.pumpAndSettle();
        expect(presses, 1);
        expect(origin, button, reason: 'the new look spreads from the button itself');
        expect(find.byWidgetPredicate((w) => w is PopupMenuItem), findsNothing);
        expect(find.text('Match device'), findsNothing);
      });
    }

    testWidgets('the button shows where a press goes: the moon by day, the sun by night', (tester) async {
      await pumpAt(tester, const Size(360, 780));
      expect(find.byTooltip('Switch to dark mode'), findsOneWidget);
      expect(find.byIcon(Icons.dark_mode_rounded), findsOneWidget);

      await pumpAt(tester, const Size(360, 780), palette: AdminPalettes.dark);
      expect(find.byTooltip('Switch to light mode'), findsOneWidget);
      expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
    });

    RotationTransition dial(IconData icon) => find
        .ancestor(of: find.byIcon(icon), matching: find.byType(RotationTransition))
        .evaluate()
        .map((e) => e.widget as RotationTransition)
        .first;

    testWidgets('the icon turns like a dial: the moon turns away as the sun turns in', (tester) async {
      await pumpAt(tester, const Size(360, 780));
      await pumpAt(tester, const Size(360, 780), palette: AdminPalettes.dark);
      await tester.pump(const Duration(milliseconds: 120));
      expect(dial(Icons.light_mode_rounded).turns.value, lessThan(0), reason: 'the sun is still turning in');
      expect(dial(Icons.dark_mode_rounded).turns.value, greaterThan(0), reason: 'the moon turns away the same way round');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.dark_mode_rounded), findsNothing);
      expect(dial(Icons.light_mode_rounded).turns.value, 0);
    });

    testWidgets('with animations removed the icon swaps at once', (tester) async {
      await pumpAt(tester, const Size(360, 780), reduceMotion: true);
      await pumpAt(tester, const Size(360, 780), palette: AdminPalettes.dark, reduceMotion: true);
      await tester.pump();
      expect(find.byIcon(Icons.dark_mode_rounded), findsNothing);
      expect(dial(Icons.light_mode_rounded).turns.value, 0);
    });

    testWidgets('every press flips light to dark and back', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      var dark = false;
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            final p = AdminPalettes.of(isDark: dark);
            return MaterialApp(
              theme: buildCareTheme(p),
              home: AdminShell(
                palette: p,
                index: 0,
                onSelected: (_) {},
                adminEmail: 'ward.admin@mediwrist-clinic.example',
                onLogout: _noop,
                onToggleAppearance: (_) => setState(() => dark = !dark),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      );
      for (final nowDark in [true, false, true, false]) {
        await tester.tap(find.byTooltip(nowDark ? 'Switch to dark mode' : 'Switch to light mode'));
        await tester.pumpAndSettle();
        expect(dark, nowDark);
        expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor, AdminPalettes.of(isDark: nowDark).canvas);
      }
    });

    testWidgets('on a phone a later page rolls in from the right and the old name leaves left', (tester) async {
      await pumpAt(tester, const Size(360, 780));
      final rest = tester.getTopLeft(title('Overview'));

      await pumpAt(tester, const Size(360, 780), index: 1);
      await tester.pump(const Duration(milliseconds: 40));
      final leaving = tester.getTopLeft(title('Overview'));
      expect(leaving.dx, lessThan(rest.dx));
      expect(leaving.dy, rest.dy);

      await tester.pump(const Duration(milliseconds: 120));
      expect(title('Overview'), findsNothing, reason: 'the old name is gone before the new one settles');
      final arriving = tester.getTopLeft(title('Device Fleet'));
      expect(arriving.dx, greaterThan(rest.dx));
      expect(arriving.dy, rest.dy);

      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title('Device Fleet')), rest);
    });

    testWidgets('on a phone an earlier page rolls in from the left', (tester) async {
      await pumpAt(tester, const Size(360, 780), index: 3);
      final rest = tester.getTopLeft(title('System & Audit'));
      await pumpAt(tester, const Size(360, 780), index: 2);
      await tester.pump(const Duration(milliseconds: 180));
      expect(tester.getTopLeft(title('Users & Links')).dx, lessThan(rest.dx));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title('Users & Links')), rest);
    });

    testWidgets('on a desktop the title rolls along the sidebar: down the list comes up from below', (tester) async {
      await pumpAt(tester, const Size(1280, 800), index: 1);
      final rest = tester.getTopLeft(title('Device Fleet'));

      await pumpAt(tester, const Size(1280, 800), index: 3);
      await tester.pump(const Duration(milliseconds: 180));
      final arriving = tester.getTopLeft(title('System & Audit'));
      expect(arriving.dy, greaterThan(rest.dy));
      expect(arriving.dx, rest.dx);
      await tester.pumpAndSettle();

      await pumpAt(tester, const Size(1280, 800), index: 0);
      await tester.pump(const Duration(milliseconds: 180));
      expect(tester.getTopLeft(title('Overview')).dy, lessThan(rest.dy), reason: 'up the list comes down from above');
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(title('Overview')), rest);
    });

    testWidgets('with animations removed the title simply swaps', (tester) async {
      await pumpAt(tester, const Size(360, 780), reduceMotion: true);
      final rest = tester.getTopLeft(title('Overview'));
      await pumpAt(tester, const Size(360, 780), index: 2, reduceMotion: true);
      await tester.pump();
      expect(title('Overview'), findsNothing);
      // Already in place and fully shown on the first frame. (The Material
      // navigation bar's own indicator fade still runs, so this checks the
      // title rather than every animation on screen.)
      expect(tester.getTopLeft(title('Users & Links')), rest);
      final fade = tester.widget<FadeTransition>(
        find.ancestor(of: title('Users & Links'), matching: find.byType(FadeTransition)).first,
      );
      expect(fade.opacity.value, 1);
    });
  });
}

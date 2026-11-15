// Development-only: renders the caregiver screens the "How to use MediWrist"
// video uses, at 3x, into video/public/howto/screens/, and writes where each
// key, field and window sits on them to video/src/howto/screens.gen.ts, so
// the video's taps and zooms land on the real thing. Run from the repo root:
//   flutter test test/_render/howto_render_test.dart
// then encode the countdown's frames (video/README.md, "How to use MediWrist").
//
// Demo data only. The patient's and the second contact's phone numbers are
// the two the owner chose for the video (2026-11-03).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/auth_screen.dart';
import 'package:mediwrist/caregiver/device_view.dart';
import 'package:mediwrist/caregiver/fall_countdown_dialog.dart';
import 'package:mediwrist/caregiver/profile_body.dart';
import 'package:mediwrist/caregiver/trends_view.dart';
import 'package:mediwrist/email_verification_screen.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';
import 'package:mediwrist/theme_controller.dart';
import 'package:mediwrist/vitals_service.dart';
import 'screens.dart';

const _out = 'video/public/howto/screens';
const _frames = 'build/howto_frames';
const _gen = 'video/src/howto/screens.gen.ts';
const _width = 360.0;
const _height = 800.0;
const _ratio = 3.0;

// Short enough to show whole in the sign-in field.
const _email = 'caregiver@example.com';
const _patient = 'Siti Aminah binti Abdullah';
const _patientPhone = '012-308 0565';
const _contact = 'Nurul Huda binti Ahmad';
const _contactPhone = '018-869 0372';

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
  String font(String lower, String upper) => File('$sdk/$lower').existsSync() ? '$sdk/$lower' : '$sdk/$upper';
  await family('Rubik', [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/Rubik-$w.ttf']);
  await family('PublicSans', [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) 'assets/fonts/PublicSans-$w.ttf']);
  await family('MaterialIcons', [font('materialicons-regular.otf', 'MaterialIcons-Regular.otf')]);
  await family('Roboto', [font('roboto-medium.ttf', 'Roboto-Medium.ttf'), font('roboto-regular.ttf', 'Roboto-Regular.ttf')]);
}

/// Like screens.dart's app(), but with animations on, for the countdown,
/// whose ring drains smoothly in the real app.
Widget _animatedApp(AppPalette p, Widget home) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildMediWristTheme(p),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling, platformBrightness: p.brightness),
    child: child!,
  ),
  home: home,
);

Widget _vitals(AppPalette p, CurrentVitals v, {double scale = 1.0, bool fall = false}) =>
    shell(p, scale, monitor(p, v), alertLit: fall);

final _clear = CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: now);
final _high = CurrentVitals(heartRate: 131, spo2: 96, lastUpdated: now);
final _fall = CurrentVitals(heartRate: 112, spo2: 96, deviceStatus: 'Danger', motionStatus: 'Fall Detected');

Widget _profile(AppPalette p, {bool editing = false, String hue = 'teal', AppBrightnessMode mode = AppBrightnessMode.system}) =>
    shell(
      p,
      1.0,
      ProfileBody(
        palette: p,
        email: _email,
        nameController: c(_patient),
        ageController: c('78'),
        contactController: c(_patientPhone),
        emergencyNameController: c(_contact),
        emergencyContactController: c(_contactPhone),
        editing: editing,
        saving: false,
        onToggleEditing: () {},
        onSave: () {},
        selectedHueId: hue,
        brightnessMode: mode,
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
      ),
      tab: 4,
      title: 'Profile',
    );

Widget _trends(AppPalette p, {int metric = 0, TrendWindow window = TrendWindow.latest}) => shell(
  p,
  1.0,
  TrendsView(
    palette: p,
    points: window == TrendWindow.week ? week : history,
    loading: false,
    thresholds: VitalThresholds(),
    metric: metric,
    onMetricChanged: (_) {},
    window: window,
    onWindowChanged: (_) {},
  ),
  tab: 1,
  title: 'Trends',
);

Widget _device(AppPalette p, {bool syncing = false, int? lastSync}) => shell(
  p,
  1.0,
  DeviceView(
    palette: p,
    device: DeviceHealth(batteryPercent: 84, signalStrength: 'Excellent', connected: true, lastSync: lastSync ?? now),
    loading: false,
    syncing: syncing,
    onRequestSync: () async {},
  ),
  tab: 3,
  title: 'Device',
);

/// The countdown as the app shows it: the dialog over the Vitals fall
/// screen, behind the barrier (as in promo_render_test.dart).
Widget _countdown(AppPalette p) => _animatedApp(
  p,
  Stack(
    children: [
      Positioned.fill(child: _vitals(p, _fall, fall: true)),
      Positioned.fill(child: ModalBarrier(color: Colors.black.withValues(alpha: 0.54))),
      Material(
        type: MaterialType.transparency,
        child: FallCountdownDialog(
          palette: p,
          seconds: 15,
          // Never completes, so the "Calling" state holds.
          onExpire: () => Completer<void>().future,
          onCancel: () async {},
          onCallNow: () async {},
        ),
      ),
    ],
  ),
);

// Where things sit. Each finder names one widget; its rectangle is written
// out in logical pixels (360 wide).
Finder _text(String s, {bool last = false}) => last ? find.text(s).last : find.text(s).first;
Finder _in<T>(Finder child) => find.ancestor(of: child, matching: find.byType(T)).first;
Finder _field(int i) => find.byType(EditableText).at(i);
Finder _button(String s, {bool last = false}) => find.ancestor(of: _text(s, last: last), matching: _isButton).first;
final _isButton = find.byWidgetPredicate((w) => w is ButtonStyleButton);
Finder _dialogButton(String s) =>
    find.ancestor(of: find.descendant(of: find.byType(AlertDialog), matching: find.text(s)), matching: _isButton).first;
Finder _labelled(String label) => find.ancestor(of: find.text(label).first, matching: find.byType(MwLabelledField)).first;

final Map<String, Finder Function()> _nav = {
  'navVitals': () => _text('Vitals', last: true),
  'navTrends': () => _text('Trends', last: true),
  'navAlerts': () => _text('Alerts', last: true),
  'navDevice': () => _text('Device', last: true),
  'navProfile': () => _text('Profile', last: true),
};

final Map<String, Finder Function()> _vitalsTargets = {
  ..._nav,
  'status': () => find.byType(MwStatusPanel),
  'heart': () => find.byType(MwReadingWindow).at(0),
  'oxygen': () => find.byType(MwReadingWindow).at(1),
  'heartTrend': () => _text('Trend'),
  'motion': () => _in<MwWindow>(_text('Motion')),
  'link': () => _text('Connected to Device'),
  'updated': () => find.textContaining('Updated'),
};

typedef _Act = Future<void> Function(WidgetTester tester);

class _Job {
  final String name;
  final Widget Function() build;
  final Map<String, Finder Function()> targets;
  final _Act? act;

  /// Taller than the phone, so the whole page is in one picture; the video
  /// scrolls it between the top bar and the navigation bar.
  final bool tall;

  /// The semantics tree of the sign-in screen trips an assertion in newer
  /// Flutter test bindings; the picture itself is unaffected.
  final bool quietSemantics;

  const _Job(this.name, this.build, this.targets, {this.act, this.tall = false, this.quietSemantics = false});
}

Future<void> _type(WidgetTester tester, int field, String text) async {
  await tester.enterText(_field(field), text);
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _scrollToEnd(WidgetTester tester) async {
  final scrollable = find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).first;
  final position = tester.state<ScrollableState>(scrollable).position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pump();
}

_Act _dialog(Future<bool> Function(BuildContext) open, {bool scroll = false}) => (tester) async {
  if (scroll) await _scrollToEnd(tester);
  unawaited(open(tester.element(find.byType(Scaffold).first)));
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
};

List<_Job> _jobs() {
  final light = palette(false);
  final profileTargets = <String, Finder Function()>{
    ..._nav,
    'identity': () => _in<MwWindow>(_text(_patient)),
    'photo': () => _text('S'),
    'camera': () => find.byTooltip('Change profile photo'),
    'pencil': () => find.byTooltip('Edit details'),
    'phoneChip': () => find.byTooltip('Copy phone number'),
    'emergency': () => _in<MwWindow>(_text('Emergency Contact')),
    'appearance': () => _in<MwWindow>(_text('Appearance')),
    'system': () => _text('System'),
    'lightMode': () => _text('Light'),
    'darkMode': () => _text('Dark'),
    'teal': () => _in<MwChoice>(_text('Teal')),
    'graphite': () => _in<MwChoice>(_text('Graphite')),
    'indigo': () => _in<MwChoice>(_text('Indigo')),
    'rose': () => _in<MwChoice>(_text('Rose')),
    'privacy': () => _in<MwWindow>(_text('Privacy')),
    'account': () => _in<MwWindow>(_text('Account')),
    'changePassword': () => _button('Change Password'),
    'logOut': () => _button('Log Out'),
    'deleteAccount': () => _button('Delete Account'),
  };
  return [
    _Job('signin', () => app(light, 1.0, const AuthScreen()), {
      'email': () => _labelled('Email address'),
      'password': () => _labelled('Password'),
      'forgot': () => _text('Forgot password?'),
      'signIn': () => _button('Sign in'),
      'google': () => _button('Sign in with Google'),
      'create': () => _text('New here? Create an account'),
    }, quietSemantics: true),
    _Job('signup', () => app(light, 1.0, const AuthScreen()), {
      'email': () => _labelled('Email address'),
      'password': () => _labelled('Password'),
      'rule': () => find.textContaining('At least 8 characters'),
      'createAccount': () => _button('Create account'),
    }, act: (tester) async {
      await tester.tap(_text('New here? Create an account'));
      await tester.pump(const Duration(milliseconds: 500));
      await _type(tester, 0, _email);
      await _type(tester, 1, 'demo-pass-1');
      await _settle(tester);
    }, quietSemantics: true),
    _Job('signin-filled', () => app(light, 1.0, const AuthScreen()), {
      'email': () => _labelled('Email address'),
      'password': () => _labelled('Password'),
      'signIn': () => _button('Sign in'),
      'google': () => _button('Sign in with Google'),
    }, act: (tester) async {
      await _type(tester, 0, _email);
      await _type(tester, 1, 'demo-pass-1');
      await _settle(tester);
    }, quietSemantics: true),
    _Job(
      'verify',
      () => app(
        light,
        1.0,
        EmailVerificationView(
          palette: light,
          email: _email,
          checking: false,
          resending: false,
          resendCooldown: 24,
          onCheck: () {},
          onResend: () {},
          onSignOut: () {},
        ),
      ),
      {'continue': () => _button('I’ve verified, continue'), 'email': () => _text(_email)},
    ),
    _Job('holding', () => app(light, 1.0, MwHoldingScreen(palette: light)), {}),
    _Job('vitals-clear', () => _vitals(light, _clear), _vitalsTargets),
    _Job('vitals-clear-x1.3', () => _vitals(light, _clear, scale: 1.3), _vitalsTargets),
    _Job('vitals-check', () => _vitals(light, _high), {..._vitalsTargets, 'headline': () => _text('Heart Rate High')}),
    _Job('vitals-fall', () => _vitals(light, _fall, fall: true), {
      ..._nav,
      'status': () => find.byType(MwStatusPanel),
      'callPatient': () => find.byType(MwCallKey),
      'markSafe': () => _button('Mark as safe'),
      'headline': () => _text('Fall Detected'),
    }),
    _Job('profile', () => _profile(light), profileTargets, tall: true),
    _Job('profile-editing', () => _profile(light, editing: true), {
      for (final MapEntry(:key, :value) in profileTargets.entries)
        if (key != 'pencil' && key != 'emergency') key: value,
      'cancelEdit': () => find.byTooltip('Cancel editing'),
      'form': () => _text('Edit Patient Details'),
      'name': () => _labelled('Patient Name'),
      'age': () => _labelled('Age'),
      'patientPhone': () => _labelled('Patient Phone'),
      'contactName': () => _labelled('Second Contact Name'),
      'contactPhone': () => _labelled('Second Contact Phone'),
      'save': () => _button('Save changes'),
    }, tall: true),
    // Making it yours: Dark chosen, then each colour in turn.
    for (final hue in ['teal', 'graphite', 'indigo', 'rose'])
      _Job('profile-$hue-dark', () => _profile(palette(true, hue), hue: hue, mode: AppBrightnessMode.dark), profileTargets, tall: true),
    _Job('profile-logout', () => _profile(light), {
      'logOut': () => _dialogButton('Log out'),
      'cancel': () => _dialogButton('Cancel'),
      'dialog': () => find.byType(AlertDialog),
    }, act: _dialog(confirmCareLogout, scroll: true)),
    _Job('alerts-list', () => shell(light, 1.0, alertsView(light, alerts), tab: 2, title: 'Alerts'), {
      ..._nav,
      'needsAttention': () => _text('Needs Attention'),
      'acknowledge': () => _button('Acknowledge'),
      'acknowledgeAll': () => _text('Acknowledge all'),
      'first': () => _in<MwWindow>(_text('Heart Rate High')),
    }),
    _Job(
      'alerts-handled',
      () => shell(light, 1.0, alertsView(light, [for (final a in alerts) a.copyWithResolved()]), tab: 2, title: 'Alerts'),
      {..._nav, 'clear': () => _text('Clear'), 'acknowledged': () => _text('Acknowledged')},
    ),
    _Job(
      'alerts-clear',
      () => shell(light, 1.0, alertsView(light, [for (final a in alerts) a.copyWithResolved()]), tab: 2, title: 'Alerts'),
      {'clear': () => _dialogButton('Clear'), 'cancel': () => _dialogButton('Cancel'), 'dialog': () => find.byType(AlertDialog)},
      act: _dialog(confirmCareClearAlerts),
    ),
    _Job('alerts-empty', () => shell(light, 1.0, alertsView(light, const []), tab: 2, title: 'Alerts'), {..._nav}),
    _Job('trends-heart', () => _trends(light), _trendTargets),
    _Job('trends-day', () => _trends(light, window: TrendWindow.day), _trendTargets),
    _Job('trends-week', () => _trends(light, window: TrendWindow.week), _trendTargets),
    _Job('trends-oxygen', () => _trends(light, metric: 1), _trendTargets),
    _Job('trends-oxygen-day', () => _trends(light, metric: 1, window: TrendWindow.day), _trendTargets),
    _Job('trends-oxygen-week', () => _trends(light, metric: 1, window: TrendWindow.week), _trendTargets),
    _Job('device', () => _device(light), _deviceTargets),
    _Job('device-refreshing', () => _device(light, syncing: true), _deviceTargets),
    _Job('device-refreshed', () => _device(light, lastSync: now + 12 * 1000), _deviceTargets),
  ];
}

final Map<String, Finder Function()> _trendTargets = {
  ..._nav,
  'heartRate': () => _text('Heart Rate'),
  'bloodOxygen': () => _text('Blood Oxygen'),
  'latest': () => _text('Latest'),
  'day': () => _text('24 Hours'),
  'week': () => _text('7 Days'),
  'stats': () => _text('Lowest'),
  'window': () => _in<MwWindow>(_text('Lowest')),
  'legend': () => find.textContaining('Safe range'),
};

final Map<String, Finder Function()> _deviceTargets = {
  ..._nav,
  'battery': () => _in<MwWindow>(_text('Battery')),
  'signal': () => _in<MwWindow>(_text('Signal')),
  'updated': () => find.textContaining('Updated'),
  'refresh': () => find.textContaining('Refresh'),
};

extension on AlertEntry {
  AlertEntry copyWithResolved() =>
      AlertEntry(id: id, title: title, message: message, type: type, timestamp: timestamp, resolved: true);
}

String _rect(Rect r) => '[${[r.left, r.top, r.width, r.height].map((v) => v.toStringAsFixed(1)).join(', ')}]';

Future<void> _capture(WidgetTester tester, GlobalKey key, String path) async {
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_loadFonts);
  final entries = <String>[];

  for (final job in _jobs()) {
    testWidgets('howto ${job.name}', (tester) async {
      final original = FlutterError.onError;
      if (job.quietSemantics) {
        FlutterError.onError = (details) {
          if (details.exception.toString().contains('semantics.dart')) return;
          original?.call(details);
        };
      }
      final key = GlobalKey();
      tester.view.physicalSize = const Size(_width * _ratio, _height * _ratio);
      tester.view.devicePixelRatio = _ratio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(RepaintBoundary(key: key, child: job.build()));
      // Let the logo's asset decode for real before the frame is taken (the
      // first screen to show it needs longer).
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      }
      await tester.pump(const Duration(seconds: 1));

      var height = _height;
      if (job.tall) {
        final scrollable = find.descendant(of: find.byType(SingleChildScrollView), matching: find.byType(Scrollable)).first;
        height = (_height + tester.state<ScrollableState>(scrollable).position.maxScrollExtent).ceilToDouble();
        tester.view.physicalSize = Size(_width * _ratio, height * _ratio);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(seconds: 1));
      }
      if (job.act != null) await job.act!(tester);
      await tester.pump(const Duration(milliseconds: 500));

      final targets = <String>[];
      for (final MapEntry(key: name, value: finder) in job.targets.entries) {
        final found = finder();
        expect(found, findsWidgets, reason: '${job.name}: $name');
        targets.add("      $name: ${_rect(tester.getRect(found.first))},");
      }
      final bars = job.tall
          ? '    bars: {top: ${tester.getRect(find.byType(MwTopBar)).bottom.toStringAsFixed(1)}, bottom: ${tester.getRect(find.byType(MwNavigationBar)).top.toStringAsFixed(1)}},\n'
          : '';
      entries.add("  '${job.name}': {\n    height: ${height.toStringAsFixed(0)},\n$bars    targets: {\n${targets.join('\n')}\n    },\n  },");
      await _capture(tester, key, '$_out/${job.name}.png');

      await tester.pumpWidget(const SizedBox());
      FlutterError.onError = original;
    });
  }

  // The countdown, frame by frame at 15 fps, from the fall to "Calling",
  // for encoding into one clip (the ring drains smoothly in the app).
  testWidgets('howto countdown frames', (tester) async {
    final key = GlobalKey();
    tester.view.physicalSize = const Size(_width * _ratio, _height * _ratio);
    tester.view.devicePixelRatio = _ratio;
    addTearDown(tester.view.reset);
    Directory(_frames)
      ..createSync(recursive: true)
      ..listSync().whereType<File>().forEach((f) => f.deleteSync());
    await tester.pumpWidget(RepaintBoundary(key: key, child: _countdown(palette(false))));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    final targets = <String>[
      "      callNow: ${_rect(tester.getRect(_button('Call now')))},",
      "      markSafe: ${_rect(tester.getRect(_button('Mark as safe', last: true)))},",
      "      dialog: ${_rect(tester.getRect(find.byType(Dialog)))},",
      "      ring: ${_rect(tester.getRect(find.text('seconds')))},",
    ];
    const fps = 15;
    const seconds = 17;
    for (var i = 0; i < fps * seconds; i++) {
      await _capture(tester, key, '$_frames/countdown-${i.toString().padLeft(4, '0')}.png');
      await tester.pump(const Duration(microseconds: 1000000 ~/ fps));
    }
    entries.add("  'countdown': {\n    height: 800,\n    targets: {\n${targets.join('\n')}\n    },\n  },");
    await tester.pumpWidget(const SizedBox());
  });

  tearDownAll(() {
    File(_gen)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(
        '// Generated by test/_render/howto_render_test.dart: do not edit.\n'
        '// Each screen in public/howto/screens/: its height in logical pixels\n'
        '// (360 wide, rendered at ${_ratio.toInt()}x), for a tall page the top bar\'s\n'
        '// bottom and the navigation bar\'s top, and where things sit on it as\n'
        '// [left, top, width, height].\n\n'
        'export const SCREENS = {\n${entries.join('\n')}\n} as const;\n\n'
        'export type ScreenName = keyof typeof SCREENS;\n',
      );
  });
}

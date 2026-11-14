import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/auth_screen.dart';
import 'package:mediwrist/care_brand.dart';
import 'package:mediwrist/care_format.dart';
import 'package:mediwrist/device_link.dart';
import 'package:mediwrist/caregiver/alerts_view.dart';
import 'package:mediwrist/caregiver/device_view.dart';
import 'package:mediwrist/caregiver/fall_countdown_dialog.dart';
import 'package:mediwrist/caregiver/monitor_view.dart';
import 'package:mediwrist/caregiver/profile_body.dart';
import 'package:mediwrist/caregiver/trends_view.dart';
import 'package:mediwrist/email_verification_screen.dart';
import 'package:mediwrist/mediwrist_logo.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';
import 'package:mediwrist/theme_controller.dart';
import 'package:mediwrist/vitals_service.dart';

/// Every caregiver screen, in every state it can show, laid out on the
/// phones the app has to survive — from a 320dp budget phone to a large
/// one — at the default font size and at the large sizes older caregivers
/// set. A RenderFlex overflow (the yellow-and-black stripes) fails the
/// test, so a layout can't regress on a small phone unnoticed.
const _phones = {'small 320dp': Size(320, 640), 'typical 360dp': Size(360, 780), 'large 412dp': Size(412, 915)};
const _textScales = [1.0, 1.3, 2.0];

Future<void> _loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await loader.load();
  }

  // Real metrics matter here: the default test font draws every glyph as
  // a square and would hide (or invent) overflows.
  for (final name in ['Rubik', 'PublicSans']) {
    await family(name, [for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) '$name-$w']);
  }
}

final _now = DateTime(2026, 9, 18, 10, 32).millisecondsSinceEpoch;

final _history = [
  for (var i = 0; i < 50; i++)
    VitalsHistoryPoint(
      heartRate: i == 31 ? 131 : 68 + (i * 7) % 23,
      spo2: i == 40 ? 90 : 95 + (i * 3) % 5,
      timestamp: _now - (49 - i) * 60 * 1000,
    ),
];

/// A week of readings, one every three hours, with one high spike.
final _week = [
  for (var i = 0; i < 56; i++)
    VitalsHistoryPoint(
      heartRate: i == 20 ? 128 : 70 + (i * 5) % 19,
      spo2: 94 + (i * 3) % 5,
      timestamp: _now - (55 - i) * 3 * 60 * 60 * 1000,
    ),
];

final _alerts = [
  AlertEntry(
    id: 'a1',
    title: 'Abnormal Heart Rate Detected',
    message: 'Heart rate reading of 131 BPM is outside the configured safe range (50-120 BPM).',
    type: 'warning',
    timestamp: _now - 5 * 60 * 1000,
    resolved: false,
  ),
  AlertEntry(
    id: 'a2',
    title: 'Fall detected',
    message: 'A fall was detected by the wristband.',
    type: 'critical',
    timestamp: _now - 26 * 60 * 60 * 1000,
    resolved: true,
  ),
  AlertEntry(
    id: 'a3',
    title: 'Device reconnected',
    message: '',
    type: 'info',
    timestamp: _now - 3 * 24 * 60 * 60 * 1000,
    resolved: false,
  ),
];

/// A controller set per test so ProfileBody has real text to lay out.
TextEditingController _c(String text) => TextEditingController(text: text);

Map<String, Widget Function(AppPalette p)> _screens() {
  void noop() {}
  Future<void> noopAsync() async {}
  final thresholds = VitalThresholds();

  Widget shell(AppPalette p, Widget body, {bool alertLit = false, int tab = 0}) => Scaffold(
    backgroundColor: p.body,
    // The longest page title.
    appBar: MwTopBar(palette: p, title: 'Live Vitals', onOpenProfile: () {}, onLogout: () {}),
    body: MwTabSwitcher(index: tab, child: body),
    bottomNavigationBar: MwNavigationBar(palette: p, selectedIndex: tab, onSelected: (_) {}, alertLit: alertLit),
  );

  MonitorView monitor(AppPalette p, CurrentVitals v, {bool stale = false, DeviceLink link = DeviceLink.connected}) =>
      MonitorView(
    palette: p,
    vitals: v,
    thresholds: thresholds,
    stale: stale,
    link: link,
    lastUpdated: '10:32\u00A0AM',
    contacting: false,
    resetting: false,
    onCallPatient: noop,
    onMarkSafe: noop,
    // With the chevrons that a tappable tile carries: the widest layout.
    onOpenTrend: (_) {},
  );

  return {
    'monitor, all clear': (p) => shell(p, monitor(p, CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: _now))),
    'monitor, out of range': (p) => shell(p, monitor(p, CurrentVitals(heartRate: 131, spo2: 89, lastUpdated: _now))),
    'monitor, waiting': (p) => shell(p, monitor(p, CurrentVitals())),
    'monitor, stale, not connected': (p) => shell(
      p,
      monitor(p, CurrentVitals(heartRate: 131, spo2: 89, lastUpdated: _now), stale: true, link: DeviceLink.disconnected),
    ),
    'monitor, silent': (p) => shell(
      p,
      monitor(p, CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: _now), stale: true, link: DeviceLink.silent),
    ),
    'monitor, fall': (p) => shell(
      p,
      monitor(p, CurrentVitals(heartRate: 112, spo2: 96, deviceStatus: 'Danger', motionStatus: 'Fall Detected')),
      alertLit: true,
    ),
    'trends, heart rate': (p) => shell(
      p,
      TrendsView(
        palette: p,
        points: _history,
        loading: false,
        thresholds: thresholds,
        metric: 0,
        onMetricChanged: (_) {},
        onWindowChanged: (_) {},
      ),
      tab: 1,
    ),
    'trends, a week': (p) => shell(
      p,
      TrendsView(
        palette: p,
        points: _week,
        loading: false,
        thresholds: thresholds,
        metric: 0,
        onMetricChanged: (_) {},
        window: TrendWindow.week,
        onWindowChanged: (_) {},
      ),
      tab: 1,
    ),
    'trends, nothing in 24 hours': (p) => shell(
      p,
      TrendsView(
        palette: p,
        points: const [],
        loading: false,
        thresholds: thresholds,
        metric: 1,
        onMetricChanged: (_) {},
        window: TrendWindow.day,
        onWindowChanged: (_) {},
      ),
      tab: 1,
    ),
    'trends, oxygen': (p) => shell(
      p,
      TrendsView(
        palette: p,
        points: _history,
        loading: false,
        thresholds: thresholds,
        metric: 1,
        onMetricChanged: (_) {},
      ),
      tab: 1,
    ),
    'trends, empty': (p) => shell(
      p,
      TrendsView(
        palette: p,
        points: const [],
        loading: false,
        thresholds: thresholds,
        metric: 0,
        onMetricChanged: (_) {},
      ),
      tab: 1,
    ),
    'trends, loading': (p) => shell(
      p,
      TrendsView(
        palette: p,
        points: const [],
        loading: true,
        thresholds: thresholds,
        metric: 0,
        onMetricChanged: (_) {},
      ),
      tab: 1,
    ),
    'alerts, loading': (p) => shell(
      p,
      AlertsView(
        palette: p,
        alerts: const [],
        loading: true,
        isDanger: false,
        contacting: false,
        resetting: false,
        onCallPatient: noop,
        onMarkSafe: noop,
        onAcknowledge: (_) {},
      ),
      tab: 2,
    ),
    'alerts, fall and history': (p) => shell(
      p,
      AlertsView(
        palette: p,
        alerts: _alerts,
        loading: false,
        isDanger: true,
        contacting: true,
        resetting: false,
        onCallPatient: noop,
        onMarkSafe: noop,
        onAcknowledge: (_) {},
        onClearAcknowledged: noop,
        clearing: true,
      ),
      tab: 2,
      alertLit: true,
    ),
    'alerts, needing attention only': (p) => shell(
      p,
      AlertsView(
        palette: p,
        alerts: [
          for (final a in _alerts)
            if (!a.resolved) a,
        ],
        loading: false,
        isDanger: false,
        contacting: false,
        resetting: false,
        onCallPatient: noop,
        onMarkSafe: noop,
        onAcknowledge: (_) {},
        onAcknowledgeAll: (_) {},
        acknowledgingAll: true,
      ),
      tab: 2,
    ),
    'alerts, all acknowledged': (p) => shell(
      p,
      AlertsView(
        palette: p,
        alerts: [
          for (final a in _alerts)
            if (a.resolved) a,
        ],
        loading: false,
        isDanger: false,
        contacting: false,
        resetting: false,
        onCallPatient: noop,
        onMarkSafe: noop,
        onAcknowledge: (_) {},
        onClearAcknowledged: noop,
      ),
      tab: 2,
    ),
    'alerts, empty': (p) => shell(
      p,
      AlertsView(
        palette: p,
        alerts: const [],
        loading: false,
        isDanger: false,
        contacting: false,
        resetting: false,
        onCallPatient: noop,
        onMarkSafe: noop,
        onAcknowledge: (_) {},
      ),
      tab: 2,
    ),
    'device, healthy': (p) => shell(
      p,
      DeviceView(
        palette: p,
        device: DeviceHealth(batteryPercent: 84, signalStrength: 'Excellent', connected: true, lastSync: _now),
        loading: false,
        syncing: false,
        onRequestSync: noopAsync,
      ),
      tab: 3,
    ),
    'device, low battery, syncing': (p) => shell(
      p,
      DeviceView(
        palette: p,
        device: DeviceHealth(batteryPercent: 12, signalStrength: 'Poor', connected: false),
        loading: false,
        syncing: true,
        onRequestSync: noopAsync,
      ),
      tab: 3,
    ),
    'device, waiting': (p) => shell(
      p,
      DeviceView(palette: p, device: DeviceHealth(), loading: false, syncing: false, onRequestSync: noopAsync),
      tab: 3,
    ),
    'device, loading': (p) => shell(
      p,
      DeviceView(palette: p, device: DeviceHealth(), loading: true, syncing: false, onRequestSync: noopAsync),
      tab: 3,
    ),
    for (final editing in [false, true])
      'profile, ${editing ? 'editing' : 'reading'}': (p) => shell(
        p,
        ProfileBody(
          palette: p,
          email: 'caregiver.account@example.com',
          nameController: _c('Siti Aminah binti Abdullah'),
          ageController: _c('78'),
          contactController: _c('+60 12-345 6789'),
          emergencyNameController: _c('Nurul Huda binti Ahmad'),
          emergencyContactController: _c('+60 13-987 6543'),
          editing: editing,
          saving: false,
          onToggleEditing: noop,
          onSave: noop,
          selectedHueId: p.id,
          brightnessMode: AppBrightnessMode.system,
          onHueSelected: (_) {},
          onBrightnessSelected: (_) {},
          shareDataWithAdmin: true,
          requireLoginOnOpen: false,
          onShareChanged: (_) {},
          onRequireLoginChanged: (_) {},
          onChangePassword: noop,
          onLogout: noop,
          onDeleteAccount: noop,
          // With the camera key: the identity window's widest layout.
          onChangePhoto: noop,
          onCopyPhone: (_) {},
          // Alert ranges with their reset key: the window's widest layout.
          thresholds: VitalThresholds(),
          thresholdsCustom: true,
          onThresholdsChanged: (_) {},
          onThresholdsReset: noop,
          // Not the standard, so "Use Standard" sits beside Apply.
          fallImpact: 175,
          onFallImpactApply: (_) async {},
        ),
        tab: 4,
      ),
    'sign in': (p) => const AuthScreen(),
    'opening the app': (p) => MwHoldingScreen(palette: p),
    'launching the app': (p) => CareLaunchSequence(palette: p, destination: null),
    'email verification': (p) => EmailVerificationView(
      palette: p,
      email: 'caregiver.account@example.com',
      checking: false,
      resending: false,
      resendCooldown: 24,
      onCheck: noop,
      onResend: noop,
      onSignOut: noop,
    ),
  };
}

Widget _app(AppPalette p, double textScale, Widget Function(AppPalette) screen) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildMediWristTheme(p),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        platformBrightness: p.brightness,
        // Loading outlines never settle; with animations off they hold a
        // steady state, as they do on a phone with "Remove animations" on.
        disableAnimations: true,
      ),
      child: child!,
    ),
    home: Builder(builder: (context) => screen(p)),
  );
}

void main() {
  setUpAll(_loadFonts);

  // The default colourway, in both modes: every colourway shares one
  // structure, so layout only needs the one a caregiver opens the app to.
  final palettes = [AppPalettes.brand, AppPalettes.resolve(AppPalettes.defaultHueId, isDark: true)];

  for (final entry in _screens().entries) {
    testWidgets('${entry.key}: no overflow on any phone or font size', (tester) async {
      addTearDown(tester.view.reset);
      for (final phone in _phones.entries) {
        tester.view.physicalSize = phone.value;
        tester.view.devicePixelRatio = 1.0;
        for (final scale in _textScales) {
          for (final p in palettes) {
            await tester.pumpWidget(_app(p, scale, entry.value));
            await tester.pump(const Duration(milliseconds: 600));
            final error = tester.takeException();
            expect(
              error,
              isNull,
              reason:
                  '${entry.key} on a ${phone.key} phone at ${scale}x text, '
                  '${p.isDark ? 'dark' : 'light'}: $error',
            );
          }
        }
      }
    });
  }

  testWidgets('fall countdown fits every phone and font size', (tester) async {
    addTearDown(tester.view.reset);
    // Plus the emulator's small-phone class the finish review flagged.
    for (final phone in {..._phones, 'small 320dp (714 tall)': const Size(320, 714)}.entries) {
      tester.view.physicalSize = phone.value;
      tester.view.devicePixelRatio = 1.0;
      for (final scale in _textScales) {
        for (final p in palettes) {
          await tester.pumpWidget(
            _app(
              p,
              scale,
              (p) => Scaffold(
                body: Builder(
                  builder: (context) => Center(
                    child: FilledButton(
                      onPressed: () => showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => FallCountdownDialog(
                          palette: p,
                          seconds: 15,
                          onExpire: () async {},
                          onCancel: () async {},
                          onCallNow: () async {},
                        ),
                      ),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('open'));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Fall Detected'), findsOneWidget);
          final error = tester.takeException();
          expect(error, isNull, reason: 'countdown on a ${phone.key} phone at ${scale}x: $error');
          // Both responses must be fully on screen without scrolling —
          // nobody should have to hunt for "Mark as safe" in an emergency.
          for (final action in ['Call now', 'Mark as safe']) {
            final rect = tester.getRect(find.text(action));
            expect(
              rect.bottom,
              lessThanOrEqualTo(phone.value.height),
              reason: '"$action" is off screen on a ${phone.key} phone at ${scale}x',
            );
          }
          // The explanation is how a caregiver learns the call is automatic;
          // it has to be readable without scrolling wherever it can
          // physically fit. A 320dp-wide phone at double-size text can't
          // hold it (about 15 characters a line); there the full wording
          // scrolls, and the scrollbar has to show instead.
          final viewport = tester.getRect(
            find.descendant(of: find.byType(FallCountdownDialog), matching: find.byType(SingleChildScrollView)),
          );
          final instruction = tester.getRect(find.textContaining('called automatically'));
          if (phone.value.width == 320 && scale == 2.0) {
            final scrollable = tester.state<ScrollableState>(
              find.descendant(of: find.byType(FallCountdownDialog), matching: find.byType(Scrollable)),
            );
            if (instruction.bottom > viewport.bottom) {
              expect(scrollable.position.maxScrollExtent, greaterThan(0));
              expect(find.byType(Scrollbar), findsOneWidget, reason: 'overflowing copy needs a visible scrollbar');
            }
          } else {
            expect(
              instruction.bottom,
              lessThanOrEqualTo(viewport.bottom + 0.5),
              reason: 'explanation clipped on a ${phone.key} phone at ${scale}x',
            );
          }
          // Tear the dialog down so its timer stops with it.
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
  });

  // A label that wraps isn't an overflow, so the matrix above can't see
  // "Syste/m" breaking inside a segment. Choice labels must stay whole.
  //
  // Every colourway is laid out here, not just the default, because the
  // chosen one is the widest: only the chosen choice carries a tick, so the
  // longest name is squeezed exactly when it is the one picked.
  testWidgets('choice labels never break across lines', (tester) async {
    addTearDown(tester.view.reset);
    final screens = _screens();
    const labels = {
      'profile, reading': ['System', 'Light', 'Dark', 'Teal', 'Graphite', 'Indigo', 'Rose'],
      'trends, heart rate': ['Heart rate', 'Blood oxygen'],
    };
    final everyWard = [...AppPalettes.allFor(isDark: false), ...AppPalettes.allFor(isDark: true)];
    for (final phone in _phones.entries) {
      tester.view.physicalSize = phone.value;
      tester.view.devicePixelRatio = 1.0;
      for (final scale in _textScales) {
        for (final p in everyWard) {
          for (final screen in labels.entries) {
            await tester.pumpWidget(_app(p, scale, screens[screen.key]!));
            await tester.pump(const Duration(milliseconds: 600));
            for (final label in screen.value) {
              for (final element in find.text(label).evaluate()) {
                final paragraph = element.renderObject! as RenderParagraph;
                final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: label.length));
                final lines = {for (final b in boxes) b.top.round()}.length;
                expect(lines, 1, reason: '"$label" wraps on a ${phone.key} phone at ${scale}x text');
                expect(
                  paragraph.getMaxIntrinsicWidth(double.infinity),
                  lessThanOrEqualTo(paragraph.size.width + 0.5),
                  reason: '"$label" is cut off on a ${phone.key} phone at ${scale}x text',
                );
              }
            }
          }
        }
      }
    }
  });

  testWidgets('the Alerts tab announces an active fall to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    final p = palettes.first;
    await tester.pumpWidget(
      _app(
        p,
        1.0,
        (p) => Scaffold(
          bottomNavigationBar: MwNavigationBar(palette: p, selectedIndex: 0, onSelected: (_) {}, alertLit: true),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Fall alert, needs attention')), findsOneWidget);
    for (final label in MwNavigationBar.labels) {
      expect(find.text(label), findsOneWidget, reason: 'every tab keeps its label');
    }
    handle.dispose();
  });

  testWidgets('the top bar carries the logo, the page name and the account menu', (tester) async {
    final handle = tester.ensureSemantics();
    final p = palettes.first;
    var profile = 0, logout = 0;
    await tester.pumpWidget(
      _app(
        p,
        1.0,
        (p) => Scaffold(
          appBar: MwTopBar(
            palette: p,
            title: 'Live Vitals',
            onOpenProfile: () => profile++,
            onLogout: () => logout++,
          ),
        ),
      ),
    );
    expect(find.byType(MediWristLogo), findsOneWidget);
    expect(find.text('Live Vitals'), findsOneWidget);
    expect(find.bySemanticsLabel('Live Vitals'), findsOneWidget);
    // Log out sits behind the menu, never one tap away.
    expect(find.byIcon(Icons.logout_rounded), findsNothing);
    final button = find.byTooltip('Account');
    expect(button, findsOneWidget);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(Mw.target));
    expect(tester.getCenter(button).dx, greaterThan(tester.getCenter(find.text('Live Vitals')).dx));

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('User Profile'));
    await tester.pumpAndSettle();
    expect(profile, 1);

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(logout, 1);
    handle.dispose();
  });

  testWidgets('without its callbacks the top bar has no account button', (tester) async {
    final p = palettes.first;
    await tester.pumpWidget(_app(p, 1.0, (p) => Scaffold(appBar: MwTopBar(palette: p, title: 'Live Vitals'))));
    expect(find.byTooltip('Account'), findsNothing);
  });

  testWidgets('each reading window opens its own trend', (tester) async {
    final p = palettes.first;
    final opened = <int>[];
    await tester.pumpWidget(
      _app(
        p,
        1.0,
        (p) => Scaffold(
          body: MonitorView(
            palette: p,
            vitals: CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: _now),
            thresholds: VitalThresholds(),
            lastUpdated: '10:32 AM',
            contacting: false,
            resetting: false,
            onCallPatient: () {},
            onMarkSafe: () {},
            onOpenTrend: opened.add,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Heart Rate'));
    await tester.tap(find.text('Blood Oxygen'));
    // Motion has no trend to open.
    await tester.tap(find.text('Motion'));
    expect(opened, [0, 1]);
  });

  testWidgets('without somewhere to go, the reading windows promise nothing', (tester) async {
    final p = palettes.first;
    await tester.pumpWidget(
      _app(
        p,
        1.0,
        (p) => Scaffold(
          body: MonitorView(
            palette: p,
            vitals: CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: _now),
            thresholds: VitalThresholds(),
            lastUpdated: '10:32 AM',
            contacting: false,
            resetting: false,
            onCallPatient: () {},
            onMarkSafe: () {},
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
  });

  testWidgets('Vitals fits on one screen on an ordinary phone, with room for the system bars', (tester) async {
    addTearDown(tester.view.reset);
    final p = palettes.first;
    const phones = {'360x780': Size(360, 780), '360x800': Size(360, 800), '393x852': Size(393, 852), '412x915': Size(412, 915)};
    final states = {
      'all clear': CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: _now),
      'out of range': CurrentVitals(heartRate: 131, spo2: 89, lastUpdated: _now),
      'waiting': CurrentVitals(),
    };
    for (final phone in phones.entries) {
      tester.view.physicalSize = phone.value;
      tester.view.devicePixelRatio = 1.0;
      // A status bar above and a gesture bar below, as on a real phone.
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      for (final state in states.entries) {
        await tester.pumpWidget(
          _app(
            p,
            1.0,
            (p) => Scaffold(
              backgroundColor: p.body,
              appBar: MwTopBar(palette: p, title: 'Live Vitals', onOpenProfile: () {}, onLogout: () {}),
              body: MonitorView(
                palette: p,
                vitals: state.value,
                thresholds: VitalThresholds(),
                lastUpdated: '10:32 AM',
                contacting: false,
                resetting: false,
                onCallPatient: () {},
                onMarkSafe: () {},
                onOpenTrend: (_) {},
              ),
              bottomNavigationBar: MwNavigationBar(palette: p, selectedIndex: 0, onSelected: (_) {}),
            ),
          ),
        );
        // The ring is fitted after the first frame is laid out.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final scroll = tester.state<ScrollableState>(
          find.descendant(of: find.byType(MonitorView), matching: find.byType(Scrollable)),
        );
        expect(
          scroll.position.maxScrollExtent,
          lessThanOrEqualTo(0.5),
          reason: '${state.key} scrolls by ${scroll.position.maxScrollExtent}dp on a ${phone.key} phone',
        );
      }
    }
  });

  testWidgets('Acknowledge latches at once, asks only once, and springs back if nothing lands', (tester) async {
    final p = palettes.first;
    final acknowledged = <String>[];
    await tester.pumpWidget(
      _app(
        p,
        1.0,
        (p) => Scaffold(
          body: AlertsView(
            palette: p,
            alerts: [_alerts.first],
            loading: false,
            isDanger: false,
            contacting: false,
            resetting: false,
            onCallPatient: () {},
            onMarkSafe: () {},
            onAcknowledge: acknowledged.add,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Acknowledge'));
    await tester.pump();
    expect(acknowledged, ['a1']);
    expect(find.text('Acknowledged'), findsOneWidget, reason: 'the key latches down as soon as it is pressed');
    expect(find.widgetWithText(FilledButton, 'Acknowledge'), findsNothing);
    await tester.tap(find.text('Acknowledged'), warnIfMissed: false);
    expect(acknowledged, ['a1'], reason: "a latched key can't acknowledge twice");
    // The alert never left the open list, so the write didn't land.
    await tester.pump(const Duration(seconds: 7));
    expect(find.widgetWithText(FilledButton, 'Acknowledge'), findsOneWidget);
  });

  group('alert summaries', () {
    AlertEntry alert(String title, String message, {String type = 'warning'}) =>
        AlertEntry(id: 'x', title: title, message: message, type: type, timestamp: 0, resolved: false);

    test('a heart-rate alert becomes a headline, a reading and its range', () {
      final s = AlertSummary.of(
        alert(
          'Abnormal Heart Rate Detected',
          'Heart rate reading of 199 BPM is outside the configured safe range (50-120 BPM).',
        ),
      );
      expect(s.headline, 'Heart Rate High');
      expect(s.reading, '199 bpm');
      expect(s.context, 'safe range 50–120');
      expect((s.value, s.unit, s.safeLow, s.safeHigh), (199, 'bpm', 50, 120));

      final low = AlertSummary.of(
        alert(
          'Abnormal Heart Rate Detected',
          'Heart rate reading of 38 BPM is outside the configured safe range (50-120 BPM).',
        ),
      );
      expect(low.headline, 'Heart Rate Low');
    });

    test('an oxygen alert becomes a headline, a reading and its minimum', () {
      final s = AlertSummary.of(
        alert('Low Blood Oxygen Detected', 'SpO2 reading of 67% is below the configured safe minimum (92%).'),
      );
      expect(s.headline, 'Blood Oxygen Low');
      expect(s.reading, '67%');
      expect(s.context, 'safe 92% and above');
      expect((s.value, s.unit, s.safeLow, s.safeHigh), (67, '%', 92, 100));
    });

    test('anything unrecognised is shown exactly as stored', () {
      final s = AlertSummary.of(alert('Device reconnected', 'The wristband is back online.', type: 'info'));
      expect(s.headline, 'Device reconnected');
      expect(s.reading, isNull);
      expect(s.context, 'The wristband is back online.');
    });
  });

  test('trend time labels run from the first reading to the latest, evenly spread', () {
    // Counting back from the latest used to leave the chart's first third
    // unlabelled (09:02, 09:19, 09:36 over a chart starting at 08:47).
    expect(trendAxisTicks(4, 4), {0, 1, 3, 4});
    expect(trendAxisTicks(49, 5), {0, 12, 25, 37, 49});
    expect(trendAxisTicks(49, 3), {0, 25, 49});
    expect(trendAxisTicks(49, 2), {0, 49});
    expect(trendAxisTicks(4, 5), {0, 1, 2, 3, 4});
    expect(trendAxisTicks(1, 5), {0, 1});
    expect(trendAxisTicks(0, 5), {0});
    for (var last = 1; last < 60; last++) {
      for (var room = 2; room <= 5; room++) {
        final ticks = trendAxisTicks(last, room).toList()..sort();
        expect(ticks.length, math.min(room, last + 1), reason: '$last readings, room for $room');
        expect(ticks.first, 0, reason: 'the first reading is always labelled');
        expect(ticks.last, last, reason: 'the latest reading is always labelled');
        final gaps = [for (var i = 1; i < ticks.length; i++) ticks[i] - ticks[i - 1]];
        expect(gaps.reduce(math.max) - gaps.reduce(math.min), lessThanOrEqualTo(1), reason: 'uneven ticks $ticks');
      }
    }
  });

  test('event times read as a caregiver would say them', () {
    final now = DateTime(2026, 9, 18, 15, 0);
    expect(careEventTime(DateTime(2026, 9, 18, 10, 32).millisecondsSinceEpoch, now: now), 'Today, 10:32\u00A0AM');
    expect(careEventTime(DateTime(2026, 9, 17, 21, 14).millisecondsSinceEpoch, now: now), 'Yesterday, 9:14\u00A0PM');
    expect(careEventTime(DateTime(2026, 9, 3, 0, 5).millisecondsSinceEpoch, now: now), '3 Sep, 12:05\u00A0AM');
  });

  test('"Updated" drops the seconds and names the day once the reading is old', () {
    final now = DateTime(2026, 9, 18, 15, 0);
    expect(careUpdatedTime(DateTime(2026, 9, 18, 9, 36, 7).millisecondsSinceEpoch, now: now), '9:36\u00A0AM');
    expect(careUpdatedTime(DateTime(2026, 9, 18, 12, 0).millisecondsSinceEpoch, now: now), '12:00\u00A0PM');
    expect(careUpdatedTime(DateTime(2026, 9, 17, 21, 14).millisecondsSinceEpoch, now: now), 'yesterday, 9:14\u00A0PM');
    expect(careUpdatedTime(DateTime(2026, 9, 3, 0, 5).millisecondsSinceEpoch, now: now), '3 Sep, 12:05\u00A0AM');
  });
}

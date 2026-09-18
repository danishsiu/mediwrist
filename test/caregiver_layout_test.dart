import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/auth_screen.dart';
import 'package:mediwrist/care_brand.dart';
import 'package:mediwrist/care_theme.dart';
import 'package:mediwrist/care_widgets.dart';
import 'package:mediwrist/caregiver/alerts_view.dart';
import 'package:mediwrist/caregiver/device_view.dart';
import 'package:mediwrist/caregiver/fall_countdown_dialog.dart';
import 'package:mediwrist/caregiver/monitor_view.dart';
import 'package:mediwrist/caregiver/profile_body.dart';
import 'package:mediwrist/caregiver/trends_view.dart';
import 'package:mediwrist/email_verification_screen.dart';
import 'package:mediwrist/theme_controller.dart';
import 'package:mediwrist/theme_palette.dart';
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

final _now = DateTime(2026, 9, 18, 10, 32).millisecondsSinceEpoch;

final _history = [
  for (var i = 0; i < 50; i++)
    VitalsHistoryPoint(
      heartRate: i == 31 ? 131 : 68 + (i * 7) % 23,
      spo2: i == 40 ? 90 : 95 + (i * 3) % 5,
      timestamp: _now - (49 - i) * 60 * 1000,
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
  final thresholds = VitalThresholds();

  Widget shell(AppPalette p, Widget body, {bool alertLit = false, int tab = 0}) => Scaffold(
    backgroundColor: p.canvas,
    appBar: CareTopBar(palette: p, title: 'Live vitals', onOpenProfile: noop, onLogout: noop),
    body: WardBackdrop(
      palette: p,
      resetKey: tab,
      child: CareTabSwitcher(index: tab, child: body),
    ),
    bottomNavigationBar: CareNavigationBar(palette: p, selectedIndex: tab, onSelected: (_) {}, alertLit: alertLit),
  );

  MonitorView monitor(AppPalette p, CurrentVitals v) => MonitorView(
    palette: p,
    vitals: v,
    thresholds: thresholds,
    lastUpdated: '10:32:05 AM',
    contacting: false,
    resetting: false,
    onCallPatient: noop,
    onMarkSafe: noop,
  );

  return {
    'monitor, all clear': (p) => shell(p, monitor(p, CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: _now))),
    'monitor, out of range': (p) => shell(p, monitor(p, CurrentVitals(heartRate: 131, spo2: 89, lastUpdated: _now))),
    'monitor, waiting': (p) => shell(p, monitor(p, CurrentVitals())),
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
        onRequestSync: noop,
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
        onRequestSync: noop,
      ),
      tab: 3,
    ),
    'device, waiting': (p) => shell(
      p,
      DeviceView(palette: p, device: DeviceHealth(), loading: false, syncing: false, onRequestSync: noop),
      tab: 3,
    ),
    'device, loading': (p) => shell(
      p,
      DeviceView(palette: p, device: DeviceHealth(), loading: true, syncing: false, onRequestSync: noop),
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
          emergencyNameController: _c(''),
          emergencyContactController: _c(''),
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
        ),
        tab: 4,
      ),
    'sign in': (p) => const AuthScreen(),
    'opening the app': (p) => CareHoldingScreen(palette: p),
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
    theme: buildCareTheme(p),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        platformBrightness: p.brightness,
        // Breathing lamps and loading outlines never settle; with
        // animations off they hold a steady state, as they do on a phone
        // with "Remove animations" on.
        disableAnimations: true,
      ),
      child: child!,
    ),
    home: Builder(builder: (context) => screen(p)),
  );
}

void main() {
  setUpAll(_loadFonts);

  final palettes = [AppPalettes.resolve('violet'), AppPalettes.resolve('violet', isDark: true)];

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
                          seconds: 30,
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
          expect(find.text('Fall detected'), findsOneWidget);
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
          // The false-alarm instruction is how a caregiver learns to cancel
          // the auto-call; it has to be readable without scrolling wherever
          // it can physically fit. A 320dp-wide phone at double-size text
          // can't hold it (about 15 characters a line) — there the full
          // wording scrolls, and the scrollbar has to show instead.
          final viewport = tester.getRect(
            find.descendant(of: find.byType(FallCountdownDialog), matching: find.byType(SingleChildScrollView)),
          );
          final instruction = tester.getRect(find.textContaining('False alarm?'));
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
              reason: 'false-alarm instruction clipped on a ${phone.key} phone at ${scale}x',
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
  testWidgets('choice labels never break across lines', (tester) async {
    addTearDown(tester.view.reset);
    final screens = _screens();
    const labels = {
      'profile, reading': ['System', 'Light', 'Dark', 'Purple', 'Clinic blue', 'Scrubs teal', 'Graphite'],
      'trends, heart rate': ['Heart rate', 'Blood oxygen'],
    };
    for (final phone in _phones.entries) {
      tester.view.physicalSize = phone.value;
      tester.view.devicePixelRatio = 1.0;
      for (final scale in _textScales) {
        for (final p in palettes) {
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
          bottomNavigationBar: CareNavigationBar(palette: p, selectedIndex: 0, onSelected: (_) {}, alertLit: true),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Fall alert, needs attention')), findsOneWidget);
    for (final label in CareNavigationBar.labels) {
      expect(find.text(label), findsOneWidget, reason: 'every tab keeps its label');
    }
    handle.dispose();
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
      expect(s.headline, 'Heart rate high');
      expect(s.reading, '199 bpm');
      expect(s.context, 'safe range 50–120');

      final low = AlertSummary.of(
        alert(
          'Abnormal Heart Rate Detected',
          'Heart rate reading of 38 BPM is outside the configured safe range (50-120 BPM).',
        ),
      );
      expect(low.headline, 'Heart rate low');
    });

    test('an oxygen alert becomes a headline, a reading and its minimum', () {
      final s = AlertSummary.of(
        alert('Low Blood Oxygen Detected', 'SpO2 reading of 67% is below the configured safe minimum (92%).'),
      );
      expect(s.headline, 'Blood oxygen low');
      expect(s.reading, '67%');
      expect(s.context, 'safe 92% and above');
    });

    test('anything unrecognised is shown exactly as stored', () {
      final s = AlertSummary.of(alert('Device reconnected', 'The wristband is back online.', type: 'info'));
      expect(s.headline, 'Device reconnected');
      expect(s.reading, isNull);
      expect(s.context, 'The wristband is back online.');
    });
  });

  test('event times read as a caregiver would say them', () {
    final now = DateTime(2026, 9, 18, 15, 0);
    expect(careEventTime(DateTime(2026, 9, 18, 10, 32).millisecondsSinceEpoch, now: now), 'Today, 10:32 AM');
    expect(careEventTime(DateTime(2026, 9, 17, 21, 14).millisecondsSinceEpoch, now: now), 'Yesterday, 9:14 PM');
    expect(careEventTime(DateTime(2026, 9, 3, 0, 5).millisecondsSinceEpoch, now: now), '3 Sep, 12:05 AM');
  });
}

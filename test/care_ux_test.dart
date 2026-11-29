import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/caregiver/alerts_view.dart';
import 'package:mediwrist/caregiver/device_view.dart';
import 'package:mediwrist/caregiver/monitor_view.dart';
import 'package:mediwrist/caregiver/profile_body.dart';
import 'package:mediwrist/caregiver/trends_view.dart';
import 'package:mediwrist/device_link.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';
import 'package:mediwrist/theme_controller.dart';
import 'package:mediwrist/vitals_service.dart';

/// The rules behind the 2026-09-25 UX pass: when a reading stops counting,
/// what the connection line says, the demo switch that holds both back,
/// Acknowledge all, thinning a week of readings without hiding an alarm,
/// and where Refresh and the caregiver's own email now live.
void main() {
  final palette = AppPalettes.brand;
  final now = DateTime(2026, 9, 25, 12, 0);
  int ago(Duration d) => now.subtract(d).millisecondsSinceEpoch;

  Widget app(Widget home) => MaterialApp(
    theme: buildMediWristTheme(palette),
    builder: (context, child) =>
        MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
    home: Scaffold(body: home),
  );

  group('reading freshness and the wristband link', () {
    test('the demo switch is off, so old readings and a disconnected band show', () {
      // The wristband writes real readings now. Turning the switch back on
      // would hide a band that has stopped sending behind "All clear".
      expect(kSeededDemoData, isFalse);
      expect(readingIsStale(ago(const Duration(days: 3)), now), isTrue);
      expect(
        deviceLink(device: DeviceHealth(batteryPercent: 50, connected: false), lastReading: null, now: now),
        DeviceLink.disconnected,
      );
    });

    test('a reading goes stale after ten minutes', () {
      expect(readingIsStale(ago(const Duration(minutes: 9)), now, seeded: false), isFalse);
      expect(readingIsStale(ago(const Duration(minutes: 11)), now, seeded: false), isTrue);
      // No reading at all has its own state; it isn't "stale".
      expect(readingIsStale(null, now, seeded: false), isFalse);
    });

    test("the band's own flag wins, then fresh readings are the evidence", () {
      DeviceLink link(DeviceHealth d, int? at) => deviceLink(device: d, lastReading: at, now: now, seeded: false);
      final fresh = ago(const Duration(minutes: 1));
      final old = ago(const Duration(hours: 2));
      expect(link(DeviceHealth(batteryPercent: 80, connected: true), fresh), DeviceLink.connected);
      expect(link(DeviceHealth(batteryPercent: 80, connected: false), fresh), DeviceLink.disconnected);
      expect(link(DeviceHealth(batteryPercent: 80, connected: true), old), DeviceLink.silent);
      // No device report at all: readings are the only evidence there is.
      expect(link(DeviceHealth(), fresh), DeviceLink.connected);
      expect(link(DeviceHealth(), null), DeviceLink.silent);
    });
  });

  group('Vitals with an old reading', () {
    Widget monitor({required bool stale, DeviceLink link = DeviceLink.connected, CurrentVitals? vitals}) => MonitorView(
      palette: palette,
      vitals: vitals ?? CurrentVitals(heartRate: 131, spo2: 98, lastUpdated: ago(const Duration(hours: 3))),
      thresholds: VitalThresholds(),
      lastUpdated: '9:00 AM',
      stale: stale,
      link: link,
      contacting: false,
      resetting: false,
      onCallPatient: () {},
      onMarkSafe: () {},
    );

    testWidgets('stops judging the wearer and says when it last heard', (tester) async {
      await tester.pumpWidget(app(monitor(stale: true)));
      expect(find.text('No Recent Readings'), findsOneWidget);
      expect(find.textContaining('Last reading 9:00'), findsOneWidget);
      // An old high reading isn't reported as "high now".
      expect(find.text('Heart Rate High'), findsNothing);
      expect(find.text('Above range'), findsNothing);
      expect(find.text('Not current'), findsNWidgets(3), reason: 'heart rate, oxygen and motion');
      // The figures stay, for context.
      expect(find.byWidgetPredicate((w) => w is MwFigure && w.text == '131'), findsOneWidget);
    });

    testWidgets('a fresh reading is judged as before, in short status words', (tester) async {
      await tester.pumpWidget(app(monitor(stale: false)));
      expect(find.text('Heart Rate High'), findsOneWidget);
      expect(find.text('Above range'), findsOneWidget);
      expect(find.text('In range'), findsOneWidget);
    });

    testWidgets('a fall still wins over an old reading', (tester) async {
      await tester.pumpWidget(
        app(
          monitor(
            stale: true,
            vitals: CurrentVitals(heartRate: 80, spo2: 97, deviceStatus: 'Danger', motionStatus: 'Fall Detected'),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Fall Detected'), findsOneWidget, reason: 'said once, in the panel, not again under Motion');
      expect(find.text('Fall alert active'), findsOneWidget);
    });

    testWidgets('the footer says what the link is, keeping the connected words exactly', (tester) async {
      for (final (link, words) in [
        (DeviceLink.connected, 'Connected to Device'),
        (DeviceLink.disconnected, 'Wristband not connected'),
        (DeviceLink.silent, 'Waiting for the wristband'),
      ]) {
        await tester.pumpWidget(app(monitor(stale: false, link: link)));
        expect(find.text(words), findsOneWidget);
      }
    });
  });

  group('Alerts', () {
    AlertEntry open(String id) => AlertEntry(
      id: id,
      title: 'Abnormal Heart Rate Detected',
      message: 'Heart rate reading of 131 BPM is outside the configured safe range (50-120 BPM).',
      type: 'warning',
      timestamp: ago(const Duration(minutes: 5)),
      resolved: false,
    );

    Widget alerts(List<AlertEntry> list, ValueChanged<List<String>> onAll) => AlertsView(
      palette: palette,
      alerts: list,
      loading: false,
      isDanger: false,
      contacting: false,
      resetting: false,
      onCallPatient: () {},
      onMarkSafe: () {},
      onAcknowledge: (_) {},
      onAcknowledgeAll: onAll,
    );

    testWidgets('Acknowledge all is offered for two or more, and sends every open id', (tester) async {
      final sent = <List<String>>[];
      await tester.pumpWidget(app(alerts([open('a')], sent.add)));
      expect(find.text('Acknowledge all'), findsNothing, reason: 'one alert has its own key');

      await tester.pumpWidget(app(alerts([open('a'), open('b')], sent.add)));
      await tester.tap(find.text('Acknowledge all'));
      expect(sent, [
        ['a', 'b'],
      ]);
    });

    testWidgets('headers are in Title Case, the same words Vitals uses', (tester) async {
      await tester.pumpWidget(app(alerts([open('a')], (_) {})));
      expect(find.text('Needs Attention'), findsOneWidget);
      expect(find.text('Heart Rate High'), findsOneWidget);
    });
  });

  group('thinning a long trend', () {
    VitalsHistoryPoint at(int i, int hr) => VitalsHistoryPoint(heartRate: hr, spo2: 97, timestamp: i);

    test('short trends are drawn whole', () {
      final points = [for (var i = 0; i < 40; i++) at(i, 70)];
      expect(trendSample(points, 60, valueOf: (p) => p.heartRate, safeMin: 50, safeMax: 120), same(points));
    });

    test('a long trend keeps every stretch, and never drops an alarm', () {
      final points = [for (var i = 0; i < 600; i++) at(i, i == 333 ? 170 : (i == 77 ? 38 : 70))];
      final drawn = trendSample(points, 60, valueOf: (p) => p.heartRate, safeMin: 50, safeMax: 120);
      expect(drawn.length, 60);
      expect(drawn.map((p) => p.heartRate), containsAll([170, 38]));
      expect(drawn.last.timestamp, 599, reason: 'the latest reading stays the end of the line');
      final times = drawn.map((p) => p.timestamp).toList();
      expect(times, orderedEquals([...times]..sort()));
    });
  });

  testWidgets('Trends offers Latest, 24 Hours and 7 Days, and names an empty window', (tester) async {
    TrendWindow? chosen;
    await tester.pumpWidget(
      app(
        TrendsView(
          palette: palette,
          points: const [],
          loading: false,
          thresholds: VitalThresholds(),
          metric: 0,
          onMetricChanged: (_) {},
          window: TrendWindow.day,
          onWindowChanged: (w) => chosen = w,
        ),
      ),
    );
    expect(find.text('No Readings in the Last 24 Hours'), findsOneWidget);
    // The span is text tabs, not a second row of keys: only the metric is keys.
    expect(find.byType(MwChoice), findsNWidgets(2));
    await tester.tap(find.text('7 Days'));
    expect(chosen, TrendWindow.week);
  });

  testWidgets('Device refreshes from beside the time it last reported', (tester) async {
    var asked = 0;
    await tester.pumpWidget(
      app(
        DeviceView(
          palette: palette,
          device: DeviceHealth(batteryPercent: 84, signalStrength: 'Good', connected: true, lastSync: ago(const Duration(minutes: 3))),
          loading: false,
          syncing: false,
          onRequestSync: () async => asked++,
        ),
      ),
    );
    expect(find.textContaining('Updated '), findsOneWidget);
    expect(find.text('Refresh wristband status'), findsNothing, reason: 'no separate section any more');
    await tester.tap(find.text('Refresh'));
    expect(asked, 1);
    expect(find.byType(RefreshIndicator), findsOneWidget, reason: 'pulling the page down asks too');
  });

  group('wristband setup from the app', () {
    final back = ago(const Duration(minutes: 1));
    test('nothing asked, or the band has been back since, is idle', () {
      expect(wristbandSetup(DeviceHealth(lastSync: back), now), WristbandSetup.idle);
      expect(
        wristbandSetup(
          DeviceHealth(
            lastSync: back,
            setupRequestedAt: ago(const Duration(minutes: 4)),
            setupOpenedAt: ago(const Duration(minutes: 3)),
          ),
          now,
        ),
        WristbandSetup.idle,
      );
    });
    test('asked waits a minute for the band, then says it never answered', () {
      // Health keeps arriving while the band hasn't polled yet: that mustn't end the wait.
      final asked = DeviceHealth(lastSync: ago(const Duration(seconds: 5)), setupRequestedAt: ago(const Duration(seconds: 15)));
      expect(wristbandSetup(asked, now), WristbandSetup.asked);
      final late = DeviceHealth(lastSync: back, setupRequestedAt: ago(const Duration(minutes: 2)));
      expect(wristbandSetup(late, now), WristbandSetup.unanswered);
      final forgotten = DeviceHealth(lastSync: back, setupRequestedAt: ago(const Duration(hours: 1)));
      expect(wristbandSetup(forgotten, now), WristbandSetup.idle);
    });
    test('open from when the band says so until it reports again', () {
      final open = DeviceHealth(
        lastSync: ago(const Duration(minutes: 3)),
        setupRequestedAt: ago(const Duration(minutes: 3)),
        setupOpenedAt: ago(const Duration(minutes: 2)),
      );
      expect(wristbandSetup(open, now), WristbandSetup.open);
      final stale = DeviceHealth(setupOpenedAt: ago(const Duration(hours: 2)));
      expect(wristbandSetup(stale, now), WristbandSetup.idle, reason: 'a band that never came back is not still open');
    });

    testWidgets('the key asks, and an open network is named with its password', (tester) async {
      var asked = 0;
      Widget view(DeviceHealth d) => app(
        DeviceView(
          palette: palette,
          device: d,
          loading: false,
          syncing: false,
          now: now,
          onRequestSync: () async {},
          onRequestSetup: () async => asked++,
        ),
      );
      await tester.pumpWidget(view(DeviceHealth(batteryPercent: 80, connected: true, lastSync: back)));
      await tester.scrollUntilVisible(find.text('Open setup network'), 100);
      await tester.tap(find.text('Open setup network'));
      expect(asked, 1);

      await tester.pumpWidget(
        view(DeviceHealth(batteryPercent: 80, lastSync: back, setupRequestedAt: ago(const Duration(seconds: 10)))),
      );
      expect(find.text('Waiting for the wristband…'), findsOneWidget);
      await tester.tap(find.text('Waiting for the wristband…'));
      expect(asked, 1, reason: 'no second request while the first is pending');

      await tester.pumpWidget(
        view(
          DeviceHealth(
            batteryPercent: 80,
            lastSync: ago(const Duration(minutes: 2)),
            setupRequestedAt: ago(const Duration(minutes: 2)),
            setupOpenedAt: ago(const Duration(minutes: 1)),
            setupNetwork: 'MediWrist-1A2B',
          ),
        ),
      );
      expect(find.text('MediWrist-1A2B'), findsOneWidget);
      expect(
        find.text(kWristbandSetupPassword.isEmpty ? 'No password' : 'Password: $kWristbandSetupPassword'),
        findsOneWidget,
      );
      expect(find.text('Open setup network'), findsNothing);
    });
  });

  testWidgets('Device does not call a silent band connected or its signal excellent', (tester) async {
    final old = DeviceHealth(
      batteryPercent: 84,
      signalStrength: 'Excellent',
      connected: true,
      lastSync: ago(const Duration(hours: 2)),
    );
    final link = deviceLink(device: old, lastReading: ago(const Duration(hours: 2)), now: DateTime.now());
    expect(link, DeviceLink.silent);
    await tester.pumpWidget(
      app(DeviceView(palette: palette, device: old, loading: false, syncing: false, link: link, onRequestSync: () async {})),
    );
    expect(find.text('Connected'), findsNothing);
    expect(find.text('Excellent'), findsNothing);
    expect(find.text('Not reporting'), findsOneWidget);
    expect(find.text('No Signal'), findsOneWidget);
  });

  testWidgets("Profile heads with the patient, and files the caregiver's email under Account", (tester) async {
    TextEditingController c(String t) => TextEditingController(text: t);
    await tester.pumpWidget(
      app(
        ProfileBody(
          palette: palette,
          email: 'carer@example.com',
          nameController: c('Siti Aminah'),
          ageController: c('78'),
          contactController: c('+60 12-345 6789'),
          emergencyNameController: c(''),
          emergencyContactController: c(''),
          editing: false,
          saving: false,
          onToggleEditing: () {},
          onSave: () {},
          selectedHueId: palette.id,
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
        ),
      ),
    );
    expect(find.text('Patient, 78 years'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget, reason: 'the name is the header, not repeated below');
    expect(find.text('Signed in as carer@example.com'), findsOneWidget);
    expect(find.text('carer@example.com'), findsNothing);
  });

  testWidgets('the fall threshold reaches the band only when Apply is pressed', (tester) async {
    TextEditingController c(String t) => TextEditingController(text: t);
    final applied = <int>[];
    await tester.pumpWidget(
      app(
        ProfileBody(
          palette: palette,
          email: 'carer@example.com',
          nameController: c('Siti Aminah'),
          ageController: c('78'),
          contactController: c(''),
          emergencyNameController: c(''),
          emergencyContactController: c(''),
          editing: false,
          saving: false,
          onToggleEditing: () {},
          onSave: () {},
          selectedHueId: palette.id,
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
          fallImpact: FallSensitivity.standard,
          onFallImpactApply: (v) async => applied.add(v),
        ),
      ),
    );
    final apply = find.widgetWithText(FilledButton, 'Apply');
    final lower = find.byTooltip('Lower Impact Threshold');
    await tester.scrollUntilVisible(lower, 200);
    expect(tester.widget<FilledButton>(apply).onPressed, isNull, reason: 'nothing to apply yet');

    await tester.tap(lower);
    await tester.tap(lower);
    await tester.pump();
    expect(find.text('Not applied yet. The wristband still uses 2.5 g.'), findsOneWidget);
    expect(applied, isEmpty, reason: 'stepping only changes the draft');

    await tester.ensureVisible(find.text('Undo'));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.textContaining('Not applied yet'), findsNothing);
    expect(tester.widget<FilledButton>(apply).onPressed, isNull);

    await tester.ensureVisible(find.byTooltip('Raise Impact Threshold'));
    await tester.tap(find.byTooltip('Raise Impact Threshold'));
    await tester.pump();
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pump();
    expect(applied, [275]);
    expect(FallSensitivity.label(275), '2.75');
    expect(FallSensitivity.label(150), '1.5');
  });

  group('profile photo and phone chip', () {
    // A real 1x1 PNG, so Image.memory has something it can decode.
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    TextEditingController c(String t) => TextEditingController(text: t);

    Widget profile({Uint8List? photo, String phone = '+60 12-345 6789', VoidCallback? onChangePhoto, ValueChanged<String>? onCopy}) =>
        ProfileBody(
          palette: palette,
          email: 'carer@example.com',
          nameController: c('Siti Aminah'),
          ageController: c('78'),
          contactController: c(phone),
          emergencyNameController: c('Nurul'),
          emergencyContactController: c(''),
          editing: false,
          saving: false,
          onToggleEditing: () {},
          onSave: () {},
          selectedHueId: palette.id,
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
          photo: photo,
          onChangePhoto: onChangePhoto,
          onCopyPhone: onCopy,
        );

    testWidgets('without a photo the initial stands in, and the camera key asks for one', (tester) async {
      var asked = 0;
      await tester.pumpWidget(app(profile(onChangePhoto: () => asked++)));
      expect(find.text('S'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      await tester.tap(find.byTooltip('Change profile photo'));
      // The photo itself is a target too.
      await tester.tap(find.text('S'));
      expect(asked, 2);
    });

    testWidgets('a saved photo replaces the initial', (tester) async {
      await tester.pumpWidget(app(profile(photo: png, onChangePhoto: () {})));
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('S'), findsNothing);
    });

    testWidgets('without somewhere to change it, there is no camera key', (tester) async {
      await tester.pumpWidget(app(profile()));
      expect(find.byTooltip('Change profile photo'), findsNothing);
    });

    testWidgets('the phone chip copies the number, and says so when there is none', (tester) async {
      final copied = <String>[];
      await tester.pumpWidget(app(profile(onCopy: copied.add)));
      await tester.tap(find.text('+60 12-345 6789'));
      expect(copied, ['+60 12-345 6789']);

      await tester.pumpWidget(app(profile(phone: '', onCopy: copied.add)));
      expect(find.text('No patient phone yet'), findsOneWidget);
    });

    testWidgets('every group is a titled window, and the page has no second heading', (tester) async {
      await tester.pumpWidget(app(profile()));
      for (final title in ['Emergency Contact', 'Appearance', 'Privacy', 'Account']) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.text('Nurul'), findsOneWidget);
      // The top bar already says "Profile".
      expect(find.text('Profile Summary'), findsNothing);
      // Edit is a pencil alone, on the right of the phone chip's line, and
      // the name and age sit centred on the photo.
      expect(find.text('Edit Details'), findsNothing);
      final pencil = tester.getCenter(find.byTooltip('Edit details'));
      final chip = tester.getCenter(find.text('+60 12-345 6789'));
      expect((pencil.dy - chip.dy).abs(), lessThan(8));
      expect(pencil.dx, greaterThan(chip.dx));
      final photo = tester.getCenter(find.text('S'));
      final words = (tester.getCenter(find.text('Siti Aminah')).dy + tester.getCenter(find.text('Patient, 78 years')).dy) / 2;
      expect((words - photo.dy).abs(), lessThan(12), reason: 'name and age centred on the photo');
    });
  });

  testWidgets('the nav bar latches the current tab with its lamp, and is not the stock NavigationBar', (tester) async {
    final handle = tester.ensureSemantics();
    var chosen = -1;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildMediWristTheme(palette),
        home: Scaffold(
          bottomNavigationBar: MwNavigationBar(palette: palette, selectedIndex: 1, onSelected: (i) => chosen = i),
        ),
      ),
    );
    expect(find.byType(NavigationBar), findsNothing);
    // Every tab keeps a lamp's room so labels never shift; only the current
    // one is lit.
    final lit = tester
        .widgetList<Opacity>(
          find.ancestor(of: find.byKey(MwLatchLamp.lampKey), matching: find.byType(Opacity)),
        )
        .where((o) => o.opacity == 1);
    expect(lit.length, 1);
    expect(tester.getSemantics(find.text('Trends')), isSemantics(isSelected: true, isButton: true));
    await tester.tap(find.text('Alerts'));
    expect(chosen, 2);
    handle.dispose();
  });

  testWidgets('reading windows say their status in words, with no indicator light', (tester) async {
    await tester.pumpWidget(
      app(
        MonitorView(
          palette: palette,
          vitals: CurrentVitals(heartRate: 72, spo2: 98, lastUpdated: ago(const Duration(minutes: 1))),
          thresholds: VitalThresholds(),
          lastUpdated: '11:59 AM',
          contacting: false,
          resetting: false,
          onCallPatient: () {},
          onMarkSafe: () {},
        ),
      ),
    );
    expect(find.text('In range'), findsNWidgets(2));
    // One light on the screen: the wristband's connection.
    expect(find.byType(MwLed), findsOneWidget);
  });

  testWidgets('an empty tab keeps its notice at the top of the page', (tester) async {
    await tester.pumpWidget(
      app(
        AlertsView(
          palette: palette,
          alerts: const [],
          loading: false,
          isDanger: false,
          contacting: false,
          resetting: false,
          onCallPatient: () {},
          onMarkSafe: () {},
          onAcknowledge: (_) {},
        ),
      ),
    );
    expect(find.text('No Alerts'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(MwEmptyNotice)).dy, lessThan(40));
  });

  testWidgets('a battery report with no time says nothing about the time', (tester) async {
    await tester.pumpWidget(
      app(
        DeviceView(
          palette: palette,
          device: DeviceHealth(batteryPercent: 12, signalStrength: 'Poor', connected: false),
          loading: false,
          syncing: false,
          onRequestSync: () async {},
        ),
      ),
    );
    expect(find.text('Not reported yet'), findsNothing);
    expect(find.textContaining('Updated'), findsNothing);
    expect(find.text('Refresh'), findsOneWidget);
  });

  testWidgets('an emergency phone number stays on one line, aligned with its label', (tester) async {
    TextEditingController c(String t) => TextEditingController(text: t);
    for (final width in [320.0, 360.0, 412.0]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(
          ProfileBody(
            palette: palette,
            email: 'carer@example.com',
            nameController: c('Siti Aminah'),
            ageController: c('78'),
            contactController: c('+60 12-345 6789'),
            emergencyNameController: c('Nurul Huda binti Ahmad'),
            emergencyContactController: c('+60 13-987 6543'),
            editing: false,
            saving: false,
            onToggleEditing: () {},
            onSave: () {},
            selectedHueId: palette.id,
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
          ),
        ),
      );
      for (final (label, value) in [('Contact Phone', '+60 13-987 6543'), ('Contact Name', 'Nurul Huda binti Ahmad')]) {
        final line = tester.renderObject<RenderParagraph>(find.text(value));
        expect(line.didExceedMaxLines, isFalse, reason: '$value wraps at ${width}dp');
        expect(
          tester.getTopLeft(find.text(value)).dx,
          moreOrLessEquals(tester.getTopLeft(find.text(label)).dx, epsilon: 0.5),
          reason: '$value starts where "$label" starts at ${width}dp',
        );
      }
    }
  });

  testWidgets('the latched choice carries a lamp; the raised ones do not', (tester) async {
    await tester.pumpWidget(
      app(
        MwSegmented<int>(
          palette: palette,
          segments: const [MwSegment(value: 0, label: 'One'), MwSegment(value: 1, label: 'Two')],
          selected: 0,
          onChanged: (_) {},
        ),
      ),
    );
    Finder lampIn(String label) => find.descendant(
      of: find.ancestor(of: find.text(label), matching: find.byType(MwChoice)),
      matching: find.byKey(const ValueKey('mw-latch-lamp')),
    );
    expect(lampIn('One'), findsOneWidget);
    expect(lampIn('Two'), findsNothing);
  });
}

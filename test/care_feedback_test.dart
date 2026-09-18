import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/care_theme.dart';
import 'package:mediwrist/care_widgets.dart';
import 'package:mediwrist/caregiver/alerts_view.dart';
import 'package:mediwrist/theme_palette.dart';
import 'package:mediwrist/vitals_service.dart';

/// The feedback pieces the layout matrix can't judge: logging out (which
/// also stops this phone's background fall monitoring) and clearing the
/// alert history must never happen on one stray tap, and a slow load must
/// read as loading rather than as a spinner or an empty screen.
void main() {
  final palette = AppPalettes.resolve('violet');

  Widget app(Widget home, {bool reduceMotion = false}) => MaterialApp(
    theme: buildCareTheme(palette),
    builder: (context, child) =>
        MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion), child: child!),
    home: home,
  );

  group('log out confirmation', () {
    Future<bool?> ask(WidgetTester tester, Future<void> Function() respond) async {
      bool? result;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async => result = await confirmCareLogout(context),
                  child: const Text('Log out icon'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Log out icon'));
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsOneWidget);
      await respond();
      await tester.pumpAndSettle();
      expect(find.text('Log out?'), findsNothing);
      return result;
    }

    testWidgets('logs out only when the caregiver confirms', (tester) async {
      final result = await ask(tester, () => tester.tap(find.widgetWithText(FilledButton, 'Log out')));
      expect(result, isTrue);
    });

    testWidgets('Cancel keeps the caregiver signed in', (tester) async {
      final result = await ask(tester, () => tester.tap(find.text('Cancel')));
      expect(result, isFalse);
    });

    testWidgets('tapping outside the dialog keeps the caregiver signed in', (tester) async {
      final result = await ask(tester, () => tester.tapAt(const Offset(4, 4)));
      expect(result, isFalse);
    });
  });

  group('clearing acknowledged alerts', () {
    AlertEntry alert(String id, {required bool resolved}) => AlertEntry(
      id: id,
      title: 'Abnormal Heart Rate Detected',
      message: 'Heart rate reading of 131 BPM is outside the configured safe range (50-120 BPM).',
      type: 'warning',
      timestamp: DateTime(2026, 9, 19, 9).millisecondsSinceEpoch,
      resolved: resolved,
    );

    Widget view(List<AlertEntry> alerts, {VoidCallback? onClear, bool clearing = false}) => app(
      Scaffold(
        body: AlertsView(
          palette: palette,
          alerts: alerts,
          loading: false,
          isDanger: false,
          contacting: false,
          resetting: false,
          onCallPatient: () {},
          onMarkSafe: () {},
          onAcknowledge: (_) {},
          onClearAcknowledged: onClear,
          clearing: clearing,
        ),
      ),
    );

    testWidgets('Clear sits on the acknowledged history and asks the screen to clear it', (tester) async {
      var cleared = 0;
      await tester.pumpWidget(
        view([alert('open', resolved: false), alert('done', resolved: true)], onClear: () => cleared++),
      );
      expect(find.text('Clear'), findsOneWidget);
      await tester.tap(find.text('Clear'));
      expect(cleared, 1);
    });

    testWidgets('nothing to clear, no button', (tester) async {
      await tester.pumpWidget(view([alert('open', resolved: false)], onClear: () {}));
      expect(find.text('Clear'), findsNothing);
    });

    testWidgets('while clearing, the button says so and can\'t be tapped twice', (tester) async {
      var cleared = 0;
      await tester.pumpWidget(view([alert('done', resolved: true)], onClear: () => cleared++, clearing: true));
      expect(find.text('Clearing…'), findsOneWidget);
      await tester.tap(find.text('Clearing…'), warnIfMissed: false);
      expect(cleared, 0);
    });

    Future<bool?> ask(WidgetTester tester, String answer) async {
      bool? result;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async => result = await confirmCareClearAlerts(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Clear acknowledged alerts?'), findsOneWidget);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('clears only after the caregiver confirms', (tester) async {
      expect(await ask(tester, 'Clear'), isTrue);
    });

    testWidgets('Cancel keeps the history', (tester) async {
      expect(await ask(tester, 'Cancel'), isFalse);
    });
  });

  group('loading notice', () {
    for (final shape in LoadingShape.values) {
      testWidgets('${shape.name}: an outline of what is coming, never a spinner', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          app(
            Scaffold(
              body: LoadingNotice(palette: palette, label: 'Loading readings', shape: shape),
            ),
          ),
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.bySemanticsLabel('Loading readings'), findsOneWidget);
        // It breathes while the stream is slow...
        expect(tester.hasRunningAnimations, isTrue);
        semantics.dispose();
      });
    }

    testWidgets('holds still when Android animations are removed', (tester) async {
      await tester.pumpWidget(
        app(
          Scaffold(body: LoadingNotice(palette: palette, label: 'Loading alerts')),
          reduceMotion: true,
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}

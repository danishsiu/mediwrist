import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/care_brand.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';

/// The launch sequence decides when the caregiver reaches the app, so its
/// hand-over rules are pinned here: never mid-intro, never before the
/// account check answers, and at once when animations are removed.
void main() {
  final palette = AppPalettes.brand;
  const app = Text('vitals page');

  Widget host(Widget? destination, {bool reduceMotion = false}) => MaterialApp(
    theme: buildMediWristTheme(palette),
    builder: (context, child) =>
        MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion), child: child!),
    home: CareLaunchSequence(palette: palette, destination: destination),
  );

  final mark = find.byKey(const ValueKey('launch'));

  testWidgets('the app is built beneath the mark, and revealed only once it has drawn', (tester) async {
    await tester.pumpWidget(host(app));
    await tester.pump(const Duration(milliseconds: 600));
    // Already built and painted underneath, so the hand-off moves nothing
    // but the mark...
    expect(find.text('vitals page'), findsOneWidget);
    // ...which still covers it mid-drawing.
    expect(mark, findsOneWidget);
    final cover = tester.widget<FadeTransition>(
      find.descendant(of: mark, matching: find.byType(FadeTransition)).first,
    );
    expect(cover.opacity.value, 1, reason: 'revealed mid-intro');

    await tester.pumpAndSettle();
    expect(find.text('vitals page'), findsOneWidget);
    expect(mark, findsNothing, reason: 'the mark should be gone once the app is in');
  });

  testWidgets('the covered app takes no taps and says nothing to a screen reader', (tester) async {
    var taps = 0;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(host(TextButton(onPressed: () => taps++, child: const Text('vitals page'))));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('vitals page'), warnIfMissed: false);
    expect(taps, 0);
    expect(find.bySemanticsLabel('vitals page'), findsNothing);

    await tester.pumpAndSettle();
    await tester.tap(find.text('vitals page'));
    expect(taps, 1);
    handle.dispose();
  });

  testWidgets('while the account check runs, the pulse keeps sweeping', (tester) async {
    await tester.pumpWidget(host(null));
    await tester.pump(CareLaunchSequence.introLength + const Duration(milliseconds: 400));
    expect(find.text('vitals page'), findsNothing);
    expect(mark, findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue, reason: 'the monitor sweep should run while waiting');

    await tester.pumpWidget(host(app));
    await tester.pumpAndSettle();
    expect(find.text('vitals page'), findsOneWidget);
    expect(mark, findsNothing);
    expect(tester.hasRunningAnimations, isFalse, reason: 'the sweep must stop after hand-over');
  });

  testWidgets('the launch is the mark alone: no tile, no name', (tester) async {
    await tester.pumpWidget(host(null));
    await tester.pump(CareLaunchSequence.introLength);
    expect(find.text('MediWrist'), findsNothing);
    expect(find.textContaining('Opening'), findsNothing);
  });

  testWidgets('with animations removed, the app opens as soon as it is ready', (tester) async {
    await tester.pumpWidget(host(null, reduceMotion: true));
    await tester.pump();
    expect(mark, findsOneWidget, reason: 'the finished mark holds while waiting');
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(host(app, reduceMotion: true));
    await tester.pumpAndSettle();
    expect(find.text('vitals page'), findsOneWidget);
    expect(mark, findsNothing);
  });

  testWidgets('both sign-in channels write in once, then hold still', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoginWall(
            palette: palette,
            minHeight: 600,
            child: LoginPulseHeader(palette: palette, tileSize: 60, tile: const SizedBox.square(dimension: 60)),
          ),
        ),
      ),
    );
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 1800));
    expect(tester.hasRunningAnimations, isFalse);
  });

  // The oxygen channel is engraved only into free body, so it has to
  // survive a screen with no free space at all rather than relying on
  // there being room below the form.
  testWidgets('the oxygen channel fits any wall, in both modes', (tester) async {
    for (final p in [AppPalettes.resolve('blue'), AppPalettes.resolve('blue', isDark: true)]) {
      for (final wallHeight in [120.0, 320.0, 600.0, 900.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildMediWristTheme(p),
            home: Scaffold(
              body: SingleChildScrollView(
                child: LoginWall(
                  palette: p,
                  minHeight: wallHeight,
                  child: const SizedBox(height: 260, width: 300),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 1800));
        expect(
          tester.takeException(),
          isNull,
          reason: 'wall of ${wallHeight}dp, ${p.isDark ? 'dark' : 'light'}',
        );
      }
    }
  });
}

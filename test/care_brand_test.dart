import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/care_brand.dart';
import 'package:mediwrist/mediwrist_logo.dart';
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

  Widget welcome({bool reduceMotion = false}) => MaterialApp(
    theme: buildMediWristTheme(palette),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: Scaffold(
          body: SignInWelcome(palette: palette, line: 'Sign in to your caregiver account'),
        ),
      ),
    ),
  );

  testWidgets('the sign-in welcome rises in once, then holds still', (tester) async {
    await tester.pumpWidget(welcome());
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text('MediWrist'), findsOneWidget);
    expect(find.text('Sign in to your caregiver account'), findsOneWidget);
    expect(find.byType(MediWristLogo), findsOneWidget);
  });

  testWidgets('with animations removed the welcome is simply there', (tester) async {
    await tester.pumpWidget(welcome(reduceMotion: true));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text('MediWrist'), findsOneWidget);
  });
}

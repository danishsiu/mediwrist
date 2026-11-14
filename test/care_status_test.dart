import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/theme/mediwrist_theme.dart';

/// The status panel is the one thing a caregiver reads in under a second,
/// so every state has to say itself three ways (the ring's shape, the words
/// and the colour) and none of them may be lost in a redesign.
void main() {
  final palette = AppPalettes.brand;

  Widget app(Widget child, {bool reduceMotion = false}) => MaterialApp(
    theme: buildMediWristTheme(palette),
    builder: (context, child) =>
        MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion), child: child!),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  test('every state has its own ring mark, so status never rests on colour alone', () {
    final marks = {for (final state in RingState.values) MwStatusRing.marksFor(state).toString()};
    expect(marks.length, RingState.values.length);
    // Only a clear ring is whole: every other state leaves a visible gap.
    for (final state in RingState.values) {
      final lit = MwStatusRing.marksFor(state).fold<double>(0, (sum, arc) => sum + arc.$2);
      expect(lit >= 360, state == RingState.clear, reason: state.name);
    }
  });

  test('every state has its own ring colour, and only a fall is red', () {
    final colors = {for (final state in RingState.values) MwStatusRing.colorFor(palette, state)};
    expect(colors.length, RingState.values.length);
    for (final state in RingState.values) {
      expect(MwStatusRing.colorFor(palette, state) == palette.danger, state == RingState.fall, reason: state.name);
    }
  });

  for (final state in RingState.values) {
    testWidgets('${state.name}: ring, headline and supporting line', (tester) async {
      await tester.pumpWidget(
        app(MwStatusPanel(palette: palette, state: state, headline: 'Headline', detail: 'Supporting line')),
      );
      expect(find.byType(MwStatusRing), findsOneWidget);
      expect(find.text('Headline'), findsOneWidget);
      expect(find.text('Supporting line'), findsOneWidget);

      // Only a fall outweighs everything else on the screen.
      await tester.pumpAndSettle();
      final style = tester.widget<AnimatedDefaultTextStyle>(
        find.ancestor(of: find.text('Headline'), matching: find.byType(AnimatedDefaultTextStyle)).first,
      );
      expect(style.style.fontWeight, state == RingState.fall ? FontWeight.w700 : FontWeight.w600);
    });
  }

  testWidgets('during a fall the Call key takes the ring\'s place, with Mark as safe beneath it', (tester) async {
    var calls = 0;
    var cleared = 0;
    await tester.pumpWidget(
      app(
        MwStatusPanel(
          palette: palette,
          state: RingState.fall,
          headline: 'Fall detected',
          lead: MwCallKey(palette: palette, onPressed: () => calls++),
          child: MwEmergencyKeys(palette: palette, showCall: false, onCall: () {}, onMarkSafe: () => cleared++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MwStatusRing), findsNothing);
    expect(find.text('Call patient'), findsOneWidget);
    expect(find.text('Mark as safe'), findsOneWidget);
    await tester.tap(find.text('Call patient'));
    await tester.tap(find.text('Mark as safe'));
    expect((calls, cleared), (1, 1));
  });

  testWidgets('a busy call says so and can\'t be pressed twice', (tester) async {
    var calls = 0;
    await tester.pumpWidget(app(MwCallKey(palette: palette, busy: true, onPressed: () => calls++)));
    expect(find.text('Calling…'), findsOneWidget);
    await tester.tap(find.text('Calling…'), warnIfMissed: false);
    expect(calls, 0);
  });

  testWidgets('a footer sits under an engraved rule, and only with one', (tester) async {
    for (final state in RingState.values) {
      await tester.pumpWidget(
        app(MwStatusPanel(palette: palette, state: state, headline: 'Headline', footer: const Text('Footer'))),
      );
      expect(find.text('Footer'), findsOneWidget);
      expect(find.byType(MwEngravedRule), findsOneWidget, reason: state.name);
      expect(
        tester.getTopLeft(find.text('Footer')).dy,
        greaterThan(tester.getBottomLeft(find.byType(MwEngravedRule)).dy),
        reason: '${state.name}: the footer belongs under the rule',
      );
    }
    await tester.pumpWidget(app(MwStatusPanel(palette: palette, state: RingState.clear, headline: 'Headline')));
    expect(find.byType(MwEngravedRule), findsNothing);
  });

  testWidgets('nothing in the panel loops, even during a fall', (tester) async {
    for (final state in RingState.values) {
      await tester.pumpWidget(
        app(MwStatusPanel(palette: palette, state: state, headline: 'Headline', footer: const Text('Footer'))),
      );
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse, reason: '${state.name} still animating after it settled');
    }
  });

  group('figures', () {
    testWidgets('a changing figure never shows a value that wasn\'t measured', (tester) async {
      // 72 to 74 must never pass through 73.
      Widget figure(String text) => app(MwFigure(text: text, style: MwType.figure(palette, size: 56)));
      await tester.pumpWidget(figure('72'));
      await tester.pumpWidget(figure('74'));
      for (var ms = 0; ms <= 260; ms += 20) {
        await tester.pump(const Duration(milliseconds: 20));
        final shown = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).toSet();
        expect(shown.intersection({'3', '5', '6'}), isEmpty, reason: 'at ${ms}ms: $shown');
        // The tens digit didn't change, so it never rolls.
        expect(find.text('7'), findsOneWidget);
      }
      await tester.pumpAndSettle();
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2'), findsNothing);
    });

    testWidgets('a blurring figure swaps its digit in place, softened, then settles sharp', (tester) async {
      Widget figure(String text) =>
          app(MwFigure(text: text, style: MwType.figure(palette, size: 56), motion: MwFigureMotion.blur));
      await tester.pumpWidget(figure('25'));
      await tester.pumpWidget(figure('20'));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(ImageFiltered), findsWidgets, reason: 'mid-swap the digits are out of focus');
      expect(
        find.descendant(of: find.byType(MwFigure), matching: find.byType(SlideTransition)),
        findsNothing,
        reason: 'nothing moves',
      );
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
      expect(find.text('5'), findsNothing);
      expect(find.byType(ImageFiltered), findsNothing, reason: 'a settled digit is sharp');
    });

    testWidgets('with animations removed, a figure changes in one cut', (tester) async {
      Widget figure(String text) =>
          app(MwFigure(text: text, style: MwType.figure(palette, size: 56)), reduceMotion: true);
      await tester.pumpWidget(figure('98'));
      await tester.pumpWidget(figure('97'));
      await tester.pump();
      expect(find.text('8'), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a figure reads as its whole value to a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(MwFigure(text: '131', style: MwType.figure(palette, size: 56))));
      expect(find.bySemanticsLabel('131'), findsOneWidget);
      handle.dispose();
    });
  });

  group('keys', () {
    test('a pressed key sinks onto its lip without changing its box', () {
      const rest = MwKeyShape(lip: Mw.lip);
      final down = rest.pressed;
      expect(down.lip, lessThan(rest.lip));
      expect(down.sink + down.lip, rest.lip, reason: 'the face moves down by exactly what the lip loses');
      const box = Rect.fromLTWH(0, 0, 200, 52);
      expect(down.getOuterPath(box).getBounds().top, greaterThan(rest.getOuterPath(box).getBounds().top));
      expect(down.getOuterPath(box).getBounds().bottom, rest.getOuterPath(box).getBounds().bottom);
    });

    testWidgets('every key is at least a full touch target', (tester) async {
      await tester.pumpWidget(
        app(
          Column(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Primary')),
              OutlinedButton(onPressed: () {}, child: const Text('Face')),
              TextButton(onPressed: () {}, child: const Text('Legend')),
              IconButton(onPressed: () {}, tooltip: 'Round', icon: const Icon(Icons.logout_rounded)),
              MwEmergencyKeys(palette: palette, onCall: () {}, onMarkSafe: () {}),
            ],
          ),
        ),
      );
      for (final type in [FilledButton, OutlinedButton, TextButton, IconButton]) {
        for (final element in find.byType(type).evaluate()) {
          final size = tester.getSize(find.byWidget(element.widget));
          expect(size.height, greaterThanOrEqualTo(Mw.target), reason: '$type is ${size.height}dp tall');
          expect(size.width, greaterThanOrEqualTo(Mw.target), reason: '$type is ${size.width}dp wide');
        }
      }
    });
  });
}

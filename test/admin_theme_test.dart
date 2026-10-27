import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/Admin%20section/admin_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The admin console's own color and its light/dark choice. Contrast for
/// both palettes is checked in theme_contrast_test.dart.
void main() {
  test('the console is the caregiver Teal by day and a lifted tint of it by night', () {
    expect(AdminPalettes.light.zone, const Color(0xFF2B616D));
    expect(AdminPalettes.light.isDark, isFalse);
    expect(AdminPalettes.dark.isDark, isTrue);
    expect(AdminPalettes.of(isDark: false), same(AdminPalettes.light));
    expect(AdminPalettes.of(isDark: true), same(AdminPalettes.dark));
  });

  group('saved appearance', () {
    test('opens light until dark is chosen', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await AdminAppearanceStore.loadDark(), isFalse);
    });

    test('the last choice comes back on the next sign-in', () async {
      SharedPreferences.setMockInitialValues({});
      await AdminAppearanceStore.save(isDark: true);
      expect(await AdminAppearanceStore.loadDark(), isTrue);
      await AdminAppearanceStore.save(isDark: false);
      expect(await AdminAppearanceStore.loadDark(), isFalse);
    });

    test('a "match device" choice saved by the earlier build, or anything unreadable, opens light', () async {
      for (final stored in ['system', 'sepia']) {
        SharedPreferences.setMockInitialValues({'admin.brightnessMode': stored});
        expect(await AdminAppearanceStore.loadDark(), isFalse, reason: stored);
      }
    });
  });

  group('switching appearance', () {
    final overlay = find.byKey(AdminAppearanceReveal.overlayKey);

    /// A stand-in console that is just its wall, light or dark.
    Future<(GlobalKey<AdminAppearanceRevealState>, void Function())> pumpConsole(
      WidgetTester tester, {
      required ValueChanged<bool> onDark,
      bool reduceMotion = false,
    }) async {
      final reveal = GlobalKey<AdminAppearanceRevealState>();
      var dark = false;
      late StateSetter setOuter;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion), child: child!),
          home: StatefulBuilder(
            builder: (context, setState) {
              setOuter = setState;
              return AdminAppearanceReveal(key: reveal, child: ColoredBox(color: AdminPalettes.of(isDark: dark).canvas));
            },
          ),
        ),
      );
      void flip() {
        setOuter(() => dark = !dark);
        onDark(dark);
      }

      return (reveal, flip);
    }

    testWidgets('the new look spreads out from the button, then the old one is gone', (tester) async {
      var dark = false;
      final (reveal, flip) = await pumpConsole(tester, onDark: (d) => dark = d);
      unawaited(reveal.currentState!.run(origin: const Offset(760, 32), change: flip));

      await tester.pump();
      expect(dark, isTrue, reason: 'switched as soon as the old look was captured');
      await tester.pump();
      expect(overlay, findsOneWidget, reason: 'the old look covers the new one while the circle grows');
      await tester.pump(AdminAppearanceReveal.duration ~/ 2);
      expect(overlay, findsOneWidget);

      await tester.pumpAndSettle();
      expect(overlay, findsNothing);
    });

    testWidgets('a second press while the old look is being captured is dropped', (tester) async {
      var flips = 0;
      final (reveal, flip) = await pumpConsole(tester, onDark: (_) => flips++);
      unawaited(reveal.currentState!.run(origin: Offset.zero, change: flip));
      unawaited(reveal.currentState!.run(origin: Offset.zero, change: flip));
      await tester.pumpAndSettle();
      expect(flips, 1);
    });

    testWidgets('a press during the reveal switches back from the look on screen', (tester) async {
      var dark = false;
      final (reveal, flip) = await pumpConsole(tester, onDark: (d) => dark = d);
      unawaited(reveal.currentState!.run(origin: Offset.zero, change: flip));
      await tester.pump();
      await tester.pump(AdminAppearanceReveal.duration ~/ 3);
      unawaited(reveal.currentState!.run(origin: Offset.zero, change: flip));
      await tester.pumpAndSettle();
      expect(dark, isFalse);
      expect(overlay, findsNothing);
    });

    testWidgets('a console that never switched closes cleanly', (tester) async {
      await pumpConsole(tester, onDark: (_) {});
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    });

    testWidgets('with animations removed it switches at once', (tester) async {
      var dark = false;
      final (reveal, flip) = await pumpConsole(tester, onDark: (d) => dark = d, reduceMotion: true);
      await reveal.currentState!.run(origin: Offset.zero, change: flip);
      expect(dark, isTrue);
      await tester.pump();
      expect(overlay, findsNothing);
    });
  });
}

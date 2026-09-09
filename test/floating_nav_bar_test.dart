import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/floating_nav_bar.dart';
import 'package:mediwrist/theme_palette.dart';

/// The patient app's five tabs, as wired in HomeScreen.
const _items = [
  NavItem(Icons.monitor_heart_rounded, 'Monitor'),
  NavItem(Icons.trending_up_rounded, 'Trends'),
  NavItem(Icons.notifications_active_outlined, 'Alerts'),
  NavItem(Icons.watch_rounded, 'Device'),
  NavItem(Icons.person_rounded, 'Profile'),
];

Widget _harness({
  required AppPalette? palette,
  Set<int> attention = const {},
  int currentIndex = 0,
  ValueChanged<int>? onTap,
}) {
  return MaterialApp(
    home: Scaffold(
      bottomNavigationBar: FloatingNavBar(
        currentIndex: currentIndex,
        onTap: onTap ?? (_) {},
        items: _items,
        palette: palette,
        attentionIndexes: attention,
      ),
    ),
  );
}

void main() {
  final light = AppPalettes.resolve('violet');
  final dark = AppPalettes.resolve('violet', isDark: true);

  testWidgets('every tab is labelled, not just the selected one', (tester) async {
    await tester.pumpWidget(_harness(palette: light));

    // The whole point of the change: an unlabelled icon is a guess, so all
    // five destinations must name themselves at all times.
    for (final item in _items) {
      expect(find.text(item.label), findsOneWidget);
    }
  });

  testWidgets('lays out without overflow on a small phone', (tester) async {
    // 320dp is about the narrowest Android phone still in use — five tabs
    // with visible labels is the case most likely to overflow.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_harness(palette: light));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in dark mode and in the admin (palette-less) variant',
      (tester) async {
    await tester.pumpWidget(_harness(palette: dark));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Admin passes no palette and drives its own dark surface — this path
    // must keep working unchanged.
    await tester.pumpWidget(_harness(palette: null));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('an attention dot appears only for flagged tabs', (tester) async {
    await tester.pumpWidget(_harness(palette: light));
    final before = tester.widgetList(find.byType(Container)).length;

    await tester.pumpWidget(_harness(palette: light, attention: const {2}));
    final after = tester.widgetList(find.byType(Container)).length;

    expect(after, greaterThan(before),
        reason: 'flagging the Alerts tab should add the dot');

    // Screen readers get told too, not just sighted users.
    expect(
      find.bySemanticsLabel(RegExp('Alerts, needs attention')),
      findsOneWidget,
    );
  });

  testWidgets('tapping a tab reports its index', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_harness(palette: light, onTap: taps.add));

    await tester.tap(find.text('Device'));
    await tester.pump();

    expect(taps, [3]);
  });
}

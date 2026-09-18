import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/floating_nav_bar.dart';

/// The admin console's mobile tabs, as wired in AdminDashboard.
const _items = [
  NavItem(Icons.dashboard_customize_outlined, 'Overview'),
  NavItem(Icons.memory_outlined, 'Device'),
  NavItem(Icons.people_outline, 'Users'),
  NavItem(Icons.shield_outlined, 'System'),
];

Widget _harness({bool darkMode = true, Set<int> attention = const {}, int currentIndex = 0, ValueChanged<int>? onTap}) {
  return MaterialApp(
    home: Scaffold(
      bottomNavigationBar: FloatingNavBar(
        currentIndex: currentIndex,
        onTap: onTap ?? (_) {},
        items: _items,
        darkMode: darkMode,
        attentionIndexes: attention,
      ),
    ),
  );
}

void main() {
  testWidgets('every tab is labelled, not just the selected one', (tester) async {
    await tester.pumpWidget(_harness());

    // An unlabelled icon is a guess, so every destination must name
    // itself at all times.
    for (final item in _items) {
      expect(find.text(item.label), findsOneWidget);
    }
  });

  testWidgets('lays out without overflow on a small phone', (tester) async {
    // 320dp is about the narrowest Android phone still in use.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_harness());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in both the dark and light admin surfaces', (tester) async {
    await tester.pumpWidget(_harness(darkMode: true));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_harness(darkMode: false));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('an attention dot appears only for flagged tabs', (tester) async {
    await tester.pumpWidget(_harness());
    final before = tester.widgetList(find.byType(Container)).length;

    await tester.pumpWidget(_harness(attention: const {2}));
    final after = tester.widgetList(find.byType(Container)).length;

    expect(after, greaterThan(before), reason: 'flagging a tab should add the dot');

    // Screen readers get told too, not just sighted users.
    expect(find.bySemanticsLabel(RegExp('Users, needs attention')), findsOneWidget);
  });

  testWidgets('tapping a tab reports its index', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_harness(onTap: taps.add));

    await tester.tap(find.text('System'));
    await tester.pump();

    expect(taps, [3]);
  });
}

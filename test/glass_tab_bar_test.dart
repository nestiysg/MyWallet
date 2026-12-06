// The floating glass tab bar (owner, Dec 2026, like WhatsApp's): tap or drag to a tab.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/shared/widgets/glass_tab_bar.dart';

const _tabs = [
  GlassTab(label: 'Home', assetPath: 'assets/images/home.svg'),
  GlassTab(label: 'Expenses', assetPath: 'assets/images/expenses.svg'),
  GlassTab(label: 'Income', assetPath: 'assets/images/income.svg'),
  GlassTab(label: 'Settings', assetPath: 'assets/images/settings.svg'),
];

void main() {
  Future<List<int>> pump(WidgetTester tester) async {
    final picked = <int>[];
    var selected = 0;
    await tester.pumpWidget(MaterialApp(
      home: StatefulBuilder(
        builder: (context, setState) => Scaffold(
          extendBody: true,
          body: const SizedBox.expand(),
          bottomNavigationBar: GlassTabBar(
            tabs: _tabs,
            selected: selected,
            onSelect: (i) => setState(() {
              picked.add(i);
              selected = i;
            }),
          ),
        ),
      ),
    ));
    return picked;
  }

  testWidgets('tapping a tab picks it and the highlight slides there', (tester) async {
    final picked = await pump(tester);
    final before = tester.getCenter(find.byKey(const Key('glass-tab-highlight')));
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(picked, [2]);
    final after = tester.getCenter(find.byKey(const Key('glass-tab-highlight')));
    expect(after.dx, greaterThan(before.dx));
    expect((after.dx - tester.getCenter(find.text('Income')).dx).abs(), lessThan(2));
  });

  testWidgets('dragging along the bar moves the highlight and picks where it stops', (tester) async {
    final picked = await pump(tester);
    final gesture = await tester.startGesture(tester.getCenter(find.text('Home')));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveTo(tester.getCenter(find.text('Settings')));
    await tester.pump();
    expect((tester.getCenter(find.byKey(const Key('glass-tab-highlight'))).dx - tester.getCenter(find.text('Settings')).dx).abs(), lessThan(30));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(picked, [3]);
  });
}

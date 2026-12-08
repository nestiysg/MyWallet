// "View All Alerts" opens every group over its budget (owner, Dec 2026: the button did nothing).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:my_wallet/modules/finance/models/finance_group_model.dart';
import 'package:my_wallet/modules/finance/models/finance_group_summary.dart';
import 'package:my_wallet/modules/finance/widgets/finance_alert_card.dart';

FinanceGroupSummary _over(String id, String name, double limit, double spent) => FinanceGroupSummary(
  group: FinanceGroupModel(
    id: id,
    groupCode: 'FGR-$id',
    name: name,
    type: FinanceGroupType.expenses,
    currency: 'SGD',
    limitAmount: limit,
    resetFrequency: BudgetResetFrequency.monthly,
    createdAt: DateTime(2020),
    updatedAt: DateTime(2020),
  ),
  spent: spent,
  scaledLimit: limit,
);

void main() {
  testWidgets('View All Alerts lists every group over budget', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final summaries = [
      _over('a', 'SG Life', 5100, 6099.71),
      _over('b', 'Loans', 500, 2420.19),
      _over('c', 'Urgent Fund', 700, 890.13),
    ];
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: FinanceAlertCard(overLimitSummaries: summaries))),
    ));
    // The card shows two; the third only in the full list.
    expect(find.text('Urgent Fund'), findsNothing);
    await tester.tap(find.byKey(const Key('view-all-alerts')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('all-alerts-sheet')), findsOneWidget);
    expect(find.text('3 groups out of budget'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('all-alerts-sheet')), matching: find.text('Urgent Fund')), findsOneWidget);
  });
}

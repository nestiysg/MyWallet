// The carry-forward card is the same size as the budget card below it (owner, Dec 2026).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:my_wallet/modules/finance/models/finance_group_model.dart';
import 'package:my_wallet/modules/finance_items/controllers/finance_items_controller.dart';
import 'package:my_wallet/modules/finance_items/services/carry_forward_service.dart';
import 'package:my_wallet/modules/finance_items/widgets/carry_forward_card.dart';
import 'package:my_wallet/modules/finance_items/widgets/finance_budget_banner.dart';
import 'package:my_wallet/shared/services/data_change_service.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Controller extends FinanceItemsController {
  // No group page arguments or API here, so not the real onInit.
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  bool get carryVisible => true;
}

final _group = FinanceGroupModel(
  id: 'g1',
  groupCode: 'FGR-1',
  name: 'Living',
  type: FinanceGroupType.expenses,
  currency: 'SGD',
  limitAmount: 5100,
  resetFrequency: BudgetResetFrequency.monthly,
  createdAt: DateTime(2020),
  updatedAt: DateTime(2020),
);

void main() {
  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<StorageService>(() => StorageService().init());
    Get.put(DataChangeService());
    Get.put(CarryForwardService().init());
  });

  for (final carried in [null, 1.48]) {
    testWidgets('same height as the budget card (${carried == null ? 'to add' : 'added'})', (tester) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final c = Get.put<FinanceItemsController>(_Controller());
      c.group.value = _group;
      c.periodSpent.value = 4262.17;
      c.periodCount.value = 40;
      c.carry.value = CarryForwardState(
        frequency: BudgetResetFrequency.monthly,
        previousStart: DateTime(2026, 11),
        currentStart: DateTime(2026, 12),
        balance: 1.48,
        carried: carried,
      );
      await tester.pumpWidget(const GetMaterialApp(
        home: Scaffold(body: Column(children: [CarryForwardCard(), FinanceBudgetBanner()])),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final card = tester.getSize(find.byType(CarryForwardCard));
      final banner = tester.getSize(find.byType(FinanceBudgetBanner));
      for (final w in find.descendant(of: find.byType(CarryForwardCard), matching: find.byWidgetPredicate((_) => true)).evaluate().take(60)) {
        final r = w.renderObject;
        if (r is RenderBox && r.hasSize) debugPrint('CARD ${w.widget.runtimeType} ${r.size}');
      }
      for (final w in find.descendant(of: find.byType(FinanceBudgetBanner), matching: find.byWidgetPredicate((_) => true)).evaluate().take(40)) {
        final r = w.renderObject;
        if (r is RenderBox && r.hasSize) debugPrint('BANNER ${w.widget.runtimeType} ${r.size}');
      }
      expect(card.height, banner.height);
      expect(find.text(carried == null ? 'Add to Dec' : 'Undo'), findsOneWidget);
      expect(find.text(carried == null ? 'November balance' : 'November · added to December'), findsOneWidget);
    });
  }
}

// A transaction without a bill photo shows its quick label's picture (owner, Dec 2026).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:my_wallet/modules/finance_items/models/finance_item_model.dart';
import 'package:my_wallet/modules/finance_items/services/quick_labels_service.dart';
import 'package:my_wallet/modules/finance_items/widgets/finance_item_row.dart';
import 'package:my_wallet/shared/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

FinanceItemModel _item(String note) => FinanceItemModel.fromJson({
  'id': 'i1', 'itemCode': 'FTX-1', 'type': 'expenses', 'groupId': 'g1', 'groupName': 'SG Life',
  'currency': 'SGD', 'amount': 27.2, 'note': note,
  'date': DateTime(2026, 12, 6).millisecondsSinceEpoch, 'isRecurring': false,
});

void main() {
  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({});
    await Get.putAsync<StorageService>(() => StorageService().init());
    Get.put(QuickLabelsService().init(sync: false));
  });

  Future<void> pump(WidgetTester tester, String note) => tester.pumpWidget(
    MaterialApp(home: Scaffold(body: FinanceItemRow(item: _item(note), onTap: () {}))),
  );

  testWidgets('"Baby" and "Baby · milk" show the Baby label\'s picture', (tester) async {
    await pump(tester, 'Baby');
    expect(find.byKey(const ValueKey('item-label-icon')), findsOneWidget);
    await pump(tester, 'Baby · milk');
    expect(find.byKey(const ValueKey('item-label-icon')), findsOneWidget);
  });

  testWidgets('a note without a label keeps the receipt sign', (tester) async {
    await pump(tester, 'Babysitter');
    expect(find.byKey(const ValueKey('item-label-icon')), findsNothing);
    expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
  });
}

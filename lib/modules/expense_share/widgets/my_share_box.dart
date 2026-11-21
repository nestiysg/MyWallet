import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../finance/models/finance_group_model.dart';
import '../../finance_items/controllers/add_finance_item_controller.dart';

/// Under the amount while the transaction is shared: this user's own share,
/// which is what counts in their expenses (or income) and cash flow, and
/// what the others owe them.
class MyShareBox extends GetView<AddFinanceItemController> {
  const MyShareBox({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.sharing) return const SizedBox.shrink();
      final form = controller.share;
      form.tick.value; // values typed in the Share section
      final amount = controller.amountValue.value;
      final mine = form.includeMe.value ? form.portion(amount, form.myValue).clamp(0.0, amount) : 0.0;
      final others = (amount - mine).clamp(0.0, double.infinity);
      final currency = controller.selectedGroup.value?.currency ?? '';
      final money = NumberFormat('#,##0.00');
      final income = controller.type.value == FinanceGroupType.income;
      return Container(
        key: const ValueKey('my-share-box'),
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.person_rounded, color: AppTheme.primaryColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your share  $currency ${money.format(mine)}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${others > 0.004 ? 'Others owe you $currency ${money.format(others)} · ' : ''}'
                    'Only your share counts in your ${income ? 'income' : 'expenses'} and cash flow.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.greyColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

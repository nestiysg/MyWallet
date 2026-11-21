import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../theme/app_theme.dart';
import '../../finance/controllers/create_finance_group_controller.dart';

/// "Shared group" on the Create / Edit Group page: invite other people to
/// add what they paid and split it.
class SharedGroupSwitch extends GetView<CreateFinanceGroupController> {
  const SharedGroupSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: controller.shared.value ? AppTheme.primaryColor.withValues(alpha: 0.08) : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: controller.shared.value ? AppTheme.primaryColor.withValues(alpha: 0.4) : AppTheme.dividerColor,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.group_rounded, color: AppTheme.primaryColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Shared group',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textColor),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Add members to this group. Each expense added to it chooses how it’s split '
                    '(equally, by percentage or exact amounts), and everyone sees who owes whom. '
                    'Recurring transactions and bill photos aren’t available in shared groups.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.greyColor, height: 1.4),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              key: const ValueKey('shared-switch'),
              value: controller.shared.value,
              activeTrackColor: AppTheme.primaryColor,
              onChanged: controller.canEdit ? (v) => controller.shared.value = v : null,
            ),
          ],
        ),
      ),
    );
  }
}

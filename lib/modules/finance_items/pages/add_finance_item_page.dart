import '../../../shared/widgets/glass_background.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../expense_share/widgets/expense_share_section.dart';
import '../../expense_share/widgets/my_share_box.dart';

import '../../../shared/constants/app_constants.dart';
import '../../../shared/widgets/custom_app_bar.dart';
import '../../../theme/app_theme.dart';
import '../controllers/add_finance_item_controller.dart';
import '../widgets/finance_item_bill_field.dart';
import '../widgets/finance_item_date_field.dart';
import '../widgets/finance_item_group_field.dart';
import '../widgets/finance_item_info_field.dart';
import '../widgets/finance_item_recurring_section.dart';
import '../widgets/finance_item_save_button.dart';
import '../widgets/finance_item_split_section.dart';
import '../widgets/finance_item_type_toggle.dart';
import '../widgets/finance_item_value_field.dart';
import '../../../shared/widgets/nestiy.dart';

class AddFinanceItemPage extends GetView<AddFinanceItemController> {
  const AddFinanceItemPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: CustomAppBar(
          leadingIcon: Icons.arrow_back,
          title: controller.pageTitle,
          leadingOnTap: () => Get.back(),
        ),
        body: GlassBackground(child: Form(
          key: controller.formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppConstants.defaultPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NestiyTip(
                        id: 'add_finance_item',
                        margin: EdgeInsets.only(bottom: 16),
                        message:
                            'Bills and salary that repeat? Turn on Recurring and I’ll add them for '
                            'you every week, month or year. You can also attach a photo of the bill.',
                      ),
                      // Opened from the Expenses or Income tab (or a
                      // group), the type is already set.
                      if (!controller.typeLocked || controller.isEditMode) ...const [
                        FinanceItemTypeToggle(),
                        SizedBox(height: 20),
                      ],
                      const FinanceItemGroupField(),
                      const SizedBox(height: 24),
                      const FinanceItemValueField(),
                      const MyShareBox(),
                      const SizedBox(height: 24),
                      const FinanceItemInfoField(),
                      const SizedBox(height: 24),
                      const FinanceItemDateField(),
                      const SizedBox(height: 24),
                      // A shared group: who paid and how it's split
                      // (no recurring transactions or bill photos there).
                      Obx(
                        () => controller.isShared
                            ? const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [FinanceItemSplitSection(), SizedBox(height: 16)],
                              )
                            : const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FinanceItemRecurringSection(),
                                  SizedBox(height: 24),
                                  FinanceItemBillField(),
                                  SizedBox(height: 24),
                                  ExpenseShareSection(),
                                  SizedBox(height: 16),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              const FinanceItemSaveButton(),
            ],
          ),
        )),
      ),
    );
  }
}

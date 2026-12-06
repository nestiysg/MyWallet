import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/glass_segmented.dart';
import '../controllers/finance_controller.dart';

/// Weekly / Monthly / Yearly / All segmented control.
class FinancePeriodSelector extends GetView<FinanceController> {
  const FinancePeriodSelector({super.key});

  static const _labels = {
    FinancePeriod.weekly: 'Weekly',
    FinancePeriod.monthly: 'Monthly',
    FinancePeriod.yearly: 'Yearly',
    FinancePeriod.all: 'All',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Obx(() {
      final keys = _labels.keys.toList();
      return GlassSegmented(
        labels: _labels.values.toList(),
        selected: keys.indexOf(controller.period.value),
        onSelect: (i) => controller.selectPeriod(keys[i]),
      );
    }),
    );
  }
}

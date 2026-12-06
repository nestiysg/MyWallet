import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/glass_segmented.dart';
import '../../finance/controllers/finance_controller.dart';

/// Weekly / Monthly / Yearly / All segmented control, sized to sit
/// inside the dashboard's Finances card (which already provides its
/// own padding — unlike `FinancePeriodSelector` on the Finance page,
/// this has no outer padding of its own).
class FinanceSummaryPeriodSelector extends GetView<FinanceController> {
  const FinanceSummaryPeriodSelector({super.key});

  static const _labels = {
    FinancePeriod.weekly: 'Weekly',
    FinancePeriod.monthly: 'Monthly',
    FinancePeriod.yearly: 'Yearly',
    FinancePeriod.all: 'All',
  };

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final keys = _labels.keys.toList();
      return GlassSegmented(
        labels: _labels.values.toList(),
        selected: keys.indexOf(controller.period.value),
        onSelect: (i) => controller.selectPeriod(keys[i]),
      );
    });
  }
}

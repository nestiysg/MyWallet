import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../theme/app_theme.dart';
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
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Obx(
        () => Row(
          children: _labels.entries.map((entry) {
            final selected = entry.key == controller.period.value;
            return Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () =>
                    controller.selectPeriod(entry.key),
                child: Container(
                  height: 30,
                  decoration: BoxDecoration(
                    // A solid deep-green pill (white text 5:1), so the chosen period
                    // stands out in the dark theme as well as the light one.
                    color: selected ? const Color(0xFF2E7D32) : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? Colors.white : AppTheme.greyColor,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

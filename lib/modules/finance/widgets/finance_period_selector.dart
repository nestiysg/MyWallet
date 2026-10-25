import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../theme/app_theme.dart';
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
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppTheme.greyTint1.withValues(alpha: 0.1),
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
      ),
    );
  }
}

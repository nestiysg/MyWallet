import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../theme/app_theme.dart';
import '../../finance/controllers/finance_controller.dart';
import 'finance_cashflow_chart.dart';
import 'finance_summary_period_nav_strip.dart';
import 'finance_summary_period_selector.dart';
import 'finance_summary_totals.dart';

/// "Finances" dashboard card — period selector, the income / expenses
/// / cashflow graph across the card, and the period's totals (which
/// the eye button hides). Shares [FinanceController] with the Expenses
/// and Income tabs, so the period and totals always stay in sync.
class FinanceSummarySection extends GetView<FinanceController> {
  const FinanceSummarySection({super.key, required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Finances',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textColor,
                ),
              ),
              GestureDetector(
                onTap: onSeeAll,
                child: Text(
                  'See All',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FinanceSummaryPeriodSelector(),
              const FinanceSummaryPeriodNavStrip(),
              const SizedBox(height: 18),
              Obx(
                () => FinanceCashflowChart(currency: controller.summaryCurrency),
              ),
              const SizedBox(height: 14),
              Divider(height: 1, color: AppTheme.dividerColor),
              const SizedBox(height: 12),
              const FinanceSummaryTotals(),
              Obx(
                () => controller.hasActiveProjection
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, size: 13, color: AppTheme.greyTint1),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Includes upcoming recurring transactions',
                                style: TextStyle(fontSize: 11, color: AppTheme.greyTint1),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

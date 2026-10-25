import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../finance/controllers/finance_controller.dart';
import '../controllers/cashflow_chart_controller.dart';

/// The period's income, expenses and total cashflow under the graph,
/// with an eye button that hides every amount on the card.
class FinanceSummaryTotals extends GetView<FinanceController> {
  const FinanceSummaryTotals({super.key});

  @override
  Widget build(BuildContext context) {
    final chart = Get.find<CashflowChartController>();
    return Obx(() {
      final hidden = chart.hidden.value;
      final currency = controller.summaryCurrency;
      final cashflow = controller.projectedCashflow;
      String money(double v) =>
          hidden ? '••••••' : '$currency ${NumberFormat('#,##0.00').format(v)}';

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Stat(
              swatch: AppTheme.chartIncome,
              label: 'Income',
              value: money(controller.projectedTotalIncome),
            ),
          ),
          Expanded(
            child: _Stat(
              swatch: AppTheme.chartExpense,
              label: 'Expenses',
              value: money(controller.projectedTotalExpense),
            ),
          ),
          Expanded(
            child: _Stat(
              swatch: AppTheme.chartCashflow,
              label: 'Cashflow',
              value: hidden ? money(0) : '${cashflow < 0 ? '-' : '+'}${money(cashflow.abs())}',
              strong: true,
            ),
          ),
          Semantics(
            button: true,
            label: hidden ? 'Show amounts' : 'Hide amounts',
            child: InkWell(
              onTap: chart.toggleHidden,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.greyTint2,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 18,
                  color: AppTheme.greyColor,
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.swatch,
    required this.label,
    required this.value,
    this.strong = false,
  });

  final Color swatch;
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: swatch, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: AppTheme.greyColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontSize: strong ? 15 : 14,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w700,
                color: AppTheme.textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

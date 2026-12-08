import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../routes/app_routes.dart';

import '../../../theme/app_theme.dart';
import '../models/finance_group_summary.dart';

String _money(double amount, String currency) =>
    '$currency ${NumberFormat('#,##0.00').format(amount)}';

// Budget/limit figures show as whole numbers — only actual spend keeps
// decimals.
String _moneyWhole(double amount, String currency) =>
    '$currency ${NumberFormat('#,##0').format(amount)}';

/// "Attention Needed" card — lists expense groups over their real
/// budget (see FinanceGroupSummary.isOverBudget). Hidden entirely when there
/// are none.
class FinanceAlertCard extends StatelessWidget {
  const FinanceAlertCard({super.key, required this.overLimitSummaries});

  final List<FinanceGroupSummary> overLimitSummaries;

  @override
  Widget build(BuildContext context) {
    if (overLimitSummaries.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.dangerSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.dangerBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppTheme.accentColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'ATTENTION NEEDED',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.accentColor,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_rounded,
                  size: 20,
                  color: AppTheme.accentColor,
                ),
              ),
            ],
          ),
          Text(
            '${overLimitSummaries.length} Groups out of budget',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 12),
          ...overLimitSummaries
              .take(2)
              .map(
                (summary) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AlertRow(summary: summary, onTap: () => _open(summary)),
                ),
              ),
          const SizedBox(height: 4),
          Material(
            color: AppTheme.accentColor.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              key: const Key('view-all-alerts'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => showAllAlerts(overLimitSummaries),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                child: Text(
                  'View All Alerts',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens a group over its budget.
void _open(FinanceGroupSummary summary) =>
    Get.toNamed(Routes.financeItems(summary.group.id, summary.group.name));

/// Every group over its budget, each opening its group (the "View All
/// Alerts" button).
Future<void> showAllAlerts(List<FinanceGroupSummary> summaries) {
  return Get.bottomSheet(
    // The panel runs to the bottom edge; only its content keeps clear of the
    // home indicator (no gap showing the screen behind).
    Container(
        key: const Key('all-alerts-sheet'),
        constraints: BoxConstraints(maxHeight: Get.height * 0.75),
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.paddingOf(Get.context!).bottom),
        decoration: BoxDecoration(
          color: AppTheme.isDark ? const Color(0xFF1E2421) : AppTheme.backgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: GlassRim(dark: AppTheme.isDark),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppTheme.dividerColor, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              summaries.length == 1 ? '1 group out of budget' : '${summaries.length} groups out of budget',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textColor),
            ),
            const SizedBox(height: 4),
            Text('Tap a group to see its transactions.', style: TextStyle(fontSize: 13, color: AppTheme.greyColor)),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: summaries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _AlertRow(
                  summary: summaries[i],
                  onTap: () {
                    Get.back();
                    _open(summaries[i]);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    isScrollControlled: true,
  );
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.summary, required this.onTap});

  final FinanceGroupSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final currency = summary.group.currency;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: _row(currency),
    );
  }

  Widget _row(String currency) {
    // A glass tile with the red mark (like every glass tile).
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.glass(radius: 16),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              color: AppTheme.accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.group.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textColor,
                  ),
                ),
                Text(
                  'Budget ${_moneyWhole(summary.budgetLimit, currency)}',
                  style: TextStyle(fontSize: 12, color: AppTheme.greyColor),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _money(summary.budgetSpent, currency),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.accentColor,
                ),
              ),
              Text(
                '${_moneyWhole(summary.diff, currency)} over',
                style: TextStyle(fontSize: 10, color: AppTheme.greyColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

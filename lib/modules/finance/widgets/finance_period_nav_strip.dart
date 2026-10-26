import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import 'finance_all_notice.dart';
import '../controllers/finance_controller.dart';

/// Prev/next navigation for Weekly/Monthly/Yearly periods: step back
/// through past weeks/months/years, and forward into coming ones that
/// already have transactions. For All, a note of what it covers.
class FinancePeriodNavStrip extends GetView<FinanceController> {
  const FinancePeriodNavStrip({super.key});

  static final _monthFormat = DateFormat('MMMM yyyy');
  static final _yearFormat = DateFormat('yyyy');
  static final _dayFormat = DateFormat('MMM d');
  static final _dayYearFormat = DateFormat('MMM d, yyyy');

  String _label(FinancePeriod period, DateTime start, DateTime end) {
    switch (period) {
      case FinancePeriod.monthly:
        return _monthFormat.format(start);
      case FinancePeriod.yearly:
        return _yearFormat.format(start);
      case FinancePeriod.weekly:
        return '${_dayFormat.format(start)} → ${_dayYearFormat.format(end)}';
      case FinancePeriod.all:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final period = controller.period.value;
      if (period == FinancePeriod.all) {
        return const FinanceAllNotice(margin: EdgeInsets.fromLTRB(16, 12, 16, 0));
      }

      final offset = controller.periodOffset.value;
      final start = period.range(offset: offset).$1;
      final end = period.fullEnd(offset: offset);
      final canGoNext = controller.canGoNext;

      return Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            _NavArrow(
              icon: Icons.chevron_left,
              onTap: controller.previousPeriod,
            ),
            Expanded(
              child: Text(
                _label(period, start, end),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _NavArrow(
              icon: Icons.chevron_right,
              onTap: canGoNext ? controller.nextPeriod : null,
            ),
          ],
        ),
      );
    });
  }
}

class _NavArrow extends StatelessWidget {
  const _NavArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 20,
          color: disabled ? AppTheme.greyTint1 : AppTheme.primaryColor,
        ),
      ),
    );
  }
}

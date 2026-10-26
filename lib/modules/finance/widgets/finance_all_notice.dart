import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../controllers/finance_controller.dart';

/// Under the period selector when All is chosen: what All covers,
/// everything from the first transaction up to today.
class FinanceAllNotice extends GetView<FinanceController> {
  const FinanceAllNotice({super.key, this.margin = const EdgeInsets.only(top: 12)});

  final EdgeInsetsGeometry margin;

  static final _date = DateFormat('d MMM yyyy');

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final first = controller.firstTransactionDate.value;
      final today = _date.format(DateTime.now());
      final text = first == null
          ? 'Showing all your data, from day 1 up to today ($today)'
          : 'Showing all your data, from day 1 (${_date.format(first)}) up to today ($today)';
      return Container(
        margin: margin,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(Icons.history_rounded, size: 16, color: AppTheme.greenText),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textColor),
              ),
            ),
          ],
        ),
      );
    });
  }
}

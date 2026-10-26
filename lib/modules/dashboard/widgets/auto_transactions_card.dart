import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../bank_mail/services/bank_mail_service.dart';

/// Home: the Automatic Transactions folder — bank email transactions
/// waiting to be checked and added to a group, or an invitation to set
/// it up.
class AutoTransactionsCard extends StatelessWidget {
  const AutoTransactionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final service = Get.find<BankMailService>();
    return Obx(() {
      final count = service.pending.length;
      final active = service.enabled.value && service.isSetUp;
      final title = 'Automatic transactions';
      final String subtitle;
      if (!active && count == 0) {
        subtitle = 'Add transactions from your bank’s alert emails';
      } else if (service.isChecking.value) {
        subtitle = 'Checking your email…';
      } else if (count == 0) {
        subtitle = 'All reviewed';
      } else {
        subtitle = '$count waiting for you to review';
      }
      return Material(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Get.toNamed(Routes.AUTO_TRANSACTIONS),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: count > 0
                    ? AppTheme.primaryColor.withValues(alpha: 0.5)
                    : AppTheme.dividerColor.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    active ? Icons.inbox_rounded : Icons.mark_email_unread_outlined,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textColor),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 12, color: AppTheme.greyColor)),
                    ],
                  ),
                ),
                if (count > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 26),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  )
                else
                  Icon(Icons.chevron_right_rounded, color: AppTheme.greyTint1),
              ],
            ),
          ),
        ),
      );
    });
  }
}

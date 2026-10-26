import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../routes/app_routes.dart';
import '../../../shared/widgets/custom_app_bar.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../../shared/widgets/nestiy.dart';
import '../../../theme/app_theme.dart';
import '../../finance/models/finance_group_model.dart';
import '../models/auto_transaction.dart';
import '../services/bank_mail_service.dart';

/// The Automatic Transactions folder: transactions found in bank alert
/// emails, each waiting to be added to a group (or dismissed).
class AutoTransactionsPage extends StatelessWidget {
  const AutoTransactionsPage({super.key});

  BankMailService get _service => Get.find<BankMailService>();

  Future<void> _checkNow() async {
    final found = await _service.check(force: true);
    if (found == null) {
      customSnackBar(
        text: _service.lastError.value ?? 'Set up bank email alerts in Settings first.',
        type: SnackBarType.error,
      );
    } else {
      customSnackBar(text: found == 0 ? 'No new bank transactions.' : '$found new bank transaction${found == 1 ? '' : 's'}.');
    }
  }

  // Opens Add Expense / Add Income with what the email said; the group is
  // chosen there. Once saved, it leaves the folder.
  Future<void> _add(AutoTransaction t) async {
    final result = await Get.toNamed(
      Routes.ADD_FINANCE_ITEM,
      arguments: {
        'type': t.isIncome ? FinanceGroupType.income : FinanceGroupType.expenses,
        'amount': t.amount,
        'note': t.note,
        'date': t.date,
        'source': 'bank_email',
      },
    );
    if (result == true) await _service.remove(t);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: CustomAppBar(
        leadingIcon: Icons.arrow_back,
        title: 'Automatic transactions',
        leadingOnTap: () => Get.back(),
        actionIcon: Icons.settings_outlined,
        actionOnTap: () => Get.toNamed(Routes.BANK_MAIL_SETTINGS),
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: _checkNow,
        child: Obx(() {
          final items = _service.pending.toList();
          final checked = _service.lastChecked.value;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _service.isChecking.value
                          ? 'Checking your email…'
                          : checked == null
                          ? 'Not checked yet'
                          : 'Checked ${_ago(checked)}',
                      style: TextStyle(fontSize: 12, color: AppTheme.greyColor),
                    ),
                  ),
                  if (_service.isSetUp)
                    SizedBox(
                      width: 128,
                      child: CustomButton(
                        label: 'Check now',
                        height: 36,
                        variant: ButtonVariant.secondary,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                        prefixIcon: const Icon(Icons.sync_rounded, size: 16),
                        iconSpacing: 6,
                        isLoading: _service.isChecking.value,
                        onPressed: _checkNow,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (items.isEmpty && (!_service.isSetUp || !_service.enabled.value))
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(
                    children: [
                      const NestiyMessage(
                        pose: NestiyPose.pointing,
                        title: 'Add transactions from your bank emails',
                        message:
                            'Tell me your email and the addresses your bank sends alerts from. '
                            'I’ll collect each transaction here for you to check and add to a group.',
                      ),
                      const SizedBox(height: 16),
                      CustomButton(
                        label: 'Set up bank email alerts',
                        prefixIcon: const Icon(Icons.mark_email_unread_outlined),
                        onPressed: () => Get.toNamed(Routes.BANK_MAIL_SETTINGS),
                      ),
                    ],
                  ),
                )
              else if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 32),
                  child: NestiyMessage(
                    pose: NestiyPose.wink,
                    title: 'All reviewed',
                    message: 'New transactions from your bank emails will wait here for you.',
                  ),
                )
              else
                for (final t in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AutoTransactionCard(
                      transaction: t,
                      onAdd: () => _add(t),
                      onDismiss: () => _service.remove(t),
                    ),
                  ),
            ],
          );
        }),
      ),
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inHours < 1) return '${d.inMinutes} min ago';
    if (d.inDays < 1) return '${d.inHours} h ago';
    return DateFormat('d MMM, h:mm a').format(t);
  }
}

class _AutoTransactionCard extends StatelessWidget {
  const _AutoTransactionCard({
    required this.transaction,
    required this.onAdd,
    required this.onDismiss,
  });

  final AutoTransaction transaction;
  final VoidCallback onAdd;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final color = t.isIncome ? AppTheme.chartIncome : AppTheme.chartExpense;
    final amount = '${t.isIncome ? '+' : '-'} ${t.currency ?? ''} ${NumberFormat('#,##0.00').format(t.amount)}'
        .replaceAll('  ', ' ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.dividerColor.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  t.isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.merchant ?? t.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.isIncome ? 'Income' : 'Expense'} · ${DateFormat('EEE d MMM, h:mm a').format(t.date)}',
                      style: TextStyle(fontSize: 12, color: AppTheme.greyColor),
                    ),
                    Text(
                      t.sender,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: AppTheme.greyTint1),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                amount,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textColor),
              ),
            ],
          ),
          if (t.snippet.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              t.snippet,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: AppTheme.greyColor, height: 1.35),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: CustomButton(
                  label: 'Dismiss',
                  variant: ButtonVariant.secondary,
                  height: 42,
                  borderColor: AppTheme.dividerColor,
                  backgroundColor: AppTheme.backgroundColor,
                  foregroundColor: AppTheme.greyColor,
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  onPressed: onDismiss,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: CustomButton(
                  label: t.isIncome ? 'Add to income' : 'Add to expenses',
                  height: 42,
                  prefixIcon: const Icon(Icons.add_rounded, size: 18),
                  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  onPressed: onAdd,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

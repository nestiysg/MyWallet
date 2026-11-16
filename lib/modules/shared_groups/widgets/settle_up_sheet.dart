import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/nestiy.dart';
import '../../../theme/app_theme.dart';
import '../models/shared_models.dart';

/// Who pays whom to settle up a shared group, and recording a payment
/// (the amount can be changed for a part payment).
class SettleUpSheet extends StatelessWidget {
  const SettleUpSheet({super.key, required this.details, required this.nameOf, required this.onSettle});

  final SharedGroupDetails details;
  final String Function(int? id) nameOf;
  final Future<bool> Function(int from, int to, double amount) onSettle;

  /// True when a payment was recorded.
  static Future<bool?> show(
    SharedGroupDetails details, {
    required String Function(int? id) nameOf,
    required Future<bool> Function(int from, int to, double amount) onSettle,
  }) => Get.bottomSheet<bool>(
    SettleUpSheet(details: details, nameOf: nameOf, onSettle: onSettle),
    isScrollControlled: true,
  );

  Future<void> _record(BuildContext context, SettleUp s) async {
    final currency = details.group.currency;
    final amount = TextEditingController(text: s.amount.toStringAsFixed(2));
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Record a payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${nameOf(s.from)} paid ${nameOf(s.to)}:'),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('settle-amount'),
              controller: amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
              decoration: InputDecoration(prefixText: '$currency '),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(key: const ValueKey('settle-confirm'), onPressed: () => Get.back(result: true), child: const Text('Record')),
        ],
      ),
    );
    // Not disposed here: the dialog still uses it while it fades out.
    final value = double.tryParse(amount.text.trim()) ?? 0;
    if (ok != true || value <= 0) return;
    if (await onSettle(s.from, s.to, value)) Get.back(result: true);
  }

  @override
  Widget build(BuildContext context) {
    final currency = details.group.currency;
    final money = NumberFormat('#,##0.00');
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Settle up', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textColor)),
            const SizedBox(height: 4),
            Text(
              'The fewest payments that square everyone up. Pay each other as you like, then record it here.',
              style: TextStyle(fontSize: 13, color: AppTheme.greyColor, height: 1.4),
            ),
            const SizedBox(height: 14),
            if (details.settleUp.isEmpty)
              const NestiyMessage(
                pose: NestiyPose.celebrate,
                title: 'Everyone is settled up',
                message: 'Nobody owes anybody in this group.',
                size: 110,
              )
            else
              for (final s in details.settleUp)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${nameOf(s.from)} → ${nameOf(s.to)}',
                              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppTheme.textColor),
                            ),
                            Text(
                              '$currency ${money.format(s.amount)}',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.accentColor),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 112,
                        child: CustomButton(
                          key: ValueKey('record-${s.from}-${s.to}'),
                          label: 'Record',
                          height: 38,
                          variant: ButtonVariant.secondary,
                          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                          onPressed: () => _record(context, s),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

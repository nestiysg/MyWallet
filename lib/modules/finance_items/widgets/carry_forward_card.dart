import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../controllers/finance_items_controller.dart';
import '../services/carry_forward_service.dart';

/// Top of a budget group that resets: last cycle's balance, a button to
/// add it to this cycle's budget, and a switch to do that automatically
/// every cycle (CarryForwardService).
class CarryForwardCard extends GetView<FinanceItemsController> {
  const CarryForwardCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = controller.carry.value;
      final group = controller.group.value;
      if (s == null || group == null) return const SizedBox.shrink();
      final service = CarryForwardService.maybe;
      final auto = service?.auto.contains(group.id) ?? false;
      final busy = controller.carryBusy.value;
      final f = s.frequency;
      final money = NumberFormat('#,##0.00');
      String amount(double v) => '${group.currency} ${money.format(v.abs())}';

      final over = s.balance < 0;
      final balanceText = s.balance == 0
          ? 'Nothing left over'
          : over
          ? 'Over by ${amount(s.balance)}'
          : '${amount(s.balance)} left over';
      final carried = s.carried;
      final status = carried == null
          ? null
          : carried == 0
          ? 'Nothing to add to ${f.thisCycle}’s budget'
          : carried > 0
          ? 'Added ${amount(carried)} to ${f.thisCycle}’s budget${auto ? ' automatically' : ''}'
          : 'Took ${amount(carried)} off ${f.thisCycle}’s budget${auto ? ' automatically' : ''}';

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          key: const Key('carry-forward-card'),
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
          decoration: BoxDecoration(
            color: AppTheme.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.redo_rounded, size: 22, color: over ? AppTheme.dangerText : AppTheme.incomeColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${f.lastCycle}’s balance',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.greyColor),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          balanceText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: over ? AppTheme.dangerText : AppTheme.textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (carried == null)
                    FilledButton(
                      key: const Key('carry-forward-add'),
                      onPressed: busy || s.balance == 0 ? null : controller.addCarry,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        minimumSize: const Size(0, 36),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text('Add to ${f.thisCycle}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    )
                  else if (!auto)
                    TextButton(
                      key: const Key('carry-forward-undo'),
                      onPressed: busy ? null : controller.undoCarry,
                      child: const Text('Undo'),
                    ),
                ],
              ),
              if (status != null) ...[
                const SizedBox(height: 6),
                Text(status, style: TextStyle(fontSize: 12, color: AppTheme.greyColor)),
              ],
              const SizedBox(height: 4),
              Divider(height: 12, color: AppTheme.dividerColor),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Carry forward automatically ${f.everyCycle}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textColor),
                    ),
                  ),
                  Switch.adaptive(
                    key: const Key('carry-forward-auto'),
                    value: auto,
                    activeTrackColor: AppTheme.primaryColor,
                    onChanged: busy ? null : controller.setCarryAuto,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }
}

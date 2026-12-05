import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/custom_button.dart';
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
      // Only on the latest period, viewed by the group's own cycle.
      if (s == null || group == null || !controller.carryVisible) return const SizedBox.shrink();
      final service = CarryForwardService.maybe;
      final auto = service?.auto.contains(group.id) ?? false;
      final busy = controller.carryBusy.value;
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
          ? 'Nothing to add to ${s.thisName}’s budget'
          : carried > 0
          ? 'Added ${amount(carried)} to ${s.thisName}’s budget${auto ? ' automatically' : ''}'
          : 'Took ${amount(carried)} off ${s.thisName}’s budget${auto ? ' automatically' : ''}';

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
                          '${s.lastName} balance',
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
                    _AddButton(
                      label: 'Add to ${s.thisName}',
                      onPressed: busy || s.balance == 0 ? null : controller.addCarry,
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
                      'Carry forward automatically ${s.everyCycle}',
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

/// Green like the + button at the bottom of the page (CustomButton.gradient).
class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: CustomButton.gradient, borderRadius: radius),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const Key('carry-forward-add'),
            borderRadius: radius,
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../shared/widgets/custom_button.dart';
import '../../../theme/app_theme.dart';
import '../controllers/finance_items_controller.dart';
import '../services/carry_forward_service.dart';

/// Top of a budget group that resets: last cycle's balance, a button to
/// add it to this cycle's budget, and a switch to do that automatically
/// every cycle (CarryForwardService). Same size as the budget card below
/// it (same padding, two text lines, a 16 px bottom line where that card
/// has its bar), so the transactions get the room.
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
      final accent = over ? AppTheme.dangerText : AppTheme.incomeColor;
      final title = s.balance == 0
          ? 'Nothing left over'
          : over
          ? '${amount(s.balance)} over'
          : '${amount(s.balance)} left over';
      final carried = s.carried;
      final subtitle = carried == null
          ? '${s.lastName} balance'
          : carried == 0
          ? '${s.lastName} · nothing to add'
          : auto
          ? '${s.lastName} · added automatically'
          : '${s.lastName} · added to ${s.thisName}';

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          key: const Key('carry-forward-card'),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                  Icon(Icons.redo_rounded, size: 22, color: accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: over ? AppTheme.dangerText : AppTheme.textColor,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.greyColor),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (carried == null)
                    _AddButton(
                      label: 'Add to ${s.thisShort}',
                      onPressed: busy || s.balance == 0 ? null : controller.addCarry,
                    )
                  else if (!auto)
                    TextButton(
                      key: const Key('carry-forward-undo'),
                      onPressed: busy ? null : controller.undoCarry,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Undo', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              // Where the budget card has its bar (10 + 6 px): the automatic switch in
              // 4 + 12 px. The whole line toggles it.
              InkWell(
                key: const Key('carry-forward-auto'),
                onTap: busy ? null : () => controller.setCarryAuto(!auto),
                child: SizedBox(
                  height: 12,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Auto-add ${s.everyCycle}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, height: 1.1, fontWeight: FontWeight.w600, color: AppTheme.greyColor),
                        ),
                      ),
                      FittedBox(
                        child: IgnorePointer(
                          child: Switch.adaptive(
                            value: auto,
                            activeTrackColor: AppTheme.primaryColor,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            onChanged: busy ? null : (_) {},
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
    final radius = BorderRadius.circular(10);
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

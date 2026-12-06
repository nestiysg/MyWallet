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
          : auto
          ? '${s.lastName} · auto-added'
          : '${s.lastName} · added';

      // Top button: Add / Undo / ✓ Added (auto). Bottom: Auto on or off. Both the same size.
      final Widget top = carried == null
          ? _CardButton(
              key: const Key('carry-forward-add'),
              label: 'Add to ${s.thisShort}',
              style: _ButtonStyle.filled,
              onPressed: busy || s.balance == 0 ? null : controller.addCarry,
            )
          : auto
          ? const _CardButton(key: Key('carry-forward-added'), label: 'Added', icon: Icons.check_rounded, style: _ButtonStyle.status)
          : _CardButton(
              key: const Key('carry-forward-undo'),
              label: 'Undo',
              style: _ButtonStyle.outlined,
              onPressed: busy ? null : controller.undoCarry,
            );
      final Widget autoButton = _CardButton(
        key: const Key('carry-forward-auto'),
        label: auto ? 'Auto: On' : 'Auto: Off',
        style: auto ? _ButtonStyle.filled : _ButtonStyle.quiet,
        onPressed: busy ? null : () => controller.setCarryAuto(!auto),
      );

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
          // The text part has the budget card's shape (two lines, then 10 + 6 px where
          // that card has its bar), so both cards are the same height; the two buttons
          // share that height on the right.
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: _buttonWidth + 8),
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
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: _buttonWidth,
                child: Column(
                  children: [
                    Expanded(child: top),
                    const SizedBox(height: 6),
                    Expanded(child: autoButton),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

const double _buttonWidth = 104;

enum _ButtonStyle { filled, outlined, quiet, status }

/// The card's two same-size buttons. Filled is green like the + button at the
/// bottom of the page (CustomButton.gradient).
class _CardButton extends StatelessWidget {
  const _CardButton({super.key, required this.label, required this.style, this.icon, this.onPressed});

  final String label;
  final _ButtonStyle style;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    final green = AppTheme.incomeColor;
    final (decoration, color) = switch (style) {
      _ButtonStyle.filled => (BoxDecoration(gradient: CustomButton.gradient, borderRadius: radius), Colors.white),
      _ButtonStyle.outlined => (
        BoxDecoration(borderRadius: radius, border: Border.all(color: AppTheme.primaryColor, width: 1.5)),
        green,
      ),
      _ButtonStyle.quiet => (
        BoxDecoration(borderRadius: radius, border: Border.all(color: AppTheme.greyColor.withValues(alpha: 0.6), width: 1.5)),
        AppTheme.greyColor,
      ),
      _ButtonStyle.status => (
        BoxDecoration(borderRadius: radius, color: AppTheme.primaryColor.withValues(alpha: 0.14)),
        green,
      ),
    };
    return Opacity(
      opacity: onPressed == null && style != _ButtonStyle.status ? 0.5 : 1,
      child: DecoratedBox(
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 15, color: color), const SizedBox(width: 3)],
                    Text(label, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/custom_textfield.dart';
import '../../../theme/app_theme.dart';
import '../../finance/models/finance_group_model.dart';
import '../controllers/add_finance_item_controller.dart';
import 'finance_section_header.dart';

/// A common transaction, one tap away: its words and icon
/// (assets/finance_categories).
class _QuickPick {
  const _QuickPick(this.label, this.icon);

  final String label;
  final String icon;
}

const _expensePicks = [
  _QuickPick('Dining', 'fastfood'),
  _QuickPick('Drinks', 'coffee'),
  _QuickPick('Groceries', 'groceries'),
  _QuickPick('Shopping', 'shopping'),
  _QuickPick('Baby', 'toys'),
  _QuickPick('Supplies', 'laundry'),
  _QuickPick('Transport', 'transport'),
  _QuickPick('Fuel', 'fuel'),
  _QuickPick('Bills', 'electricity'),
  _QuickPick('Health', 'medical'),
  _QuickPick('Fun', 'movie'),
  _QuickPick('Gift', 'gift'),
];

const _incomePicks = [
  _QuickPick('Salary', 'income'),
  _QuickPick('Bonus', 'wallet'),
  _QuickPick('Refund', 'creditcard'),
  _QuickPick('Interest', 'investments'),
  _QuickPick('Gift', 'gift'),
  _QuickPick('Sale', 'shopping'),
];

/// Required free-text note field ("What was this for?"), with quick
/// picks above it for the most common ones.
class FinanceItemInfoField extends GetView<AddFinanceItemController> {
  const FinanceItemInfoField({super.key});

  // Tapping a pick writes it in; tapping it again clears it. Anything
  // typed after a pick (e.g. "Dining · team lunch") is kept when
  // switching to another pick.
  void _pick(String label) {
    final text = controller.noteController.text;
    String? current;
    for (final p in [..._expensePicks, ..._incomePicks]) {
      if (text == p.label || text.startsWith('${p.label} · ')) current = p.label;
    }
    final String next;
    if (current == label) {
      next = text.length > label.length ? text.substring(label.length + 3) : '';
    } else if (current != null) {
      next = label + text.substring(current.length);
    } else {
      next = text.trim().isEmpty ? label : '$label · ${text.trim()}';
    }
    controller.noteController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FinanceSectionHeader(icon: Icons.notes_rounded, label: 'Info'),
        Obx(() {
          final picks = controller.type.value == FinanceGroupType.income
              ? _incomePicks
              : _expensePicks;
          return ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller.noteController,
            builder: (context, value, _) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in picks)
                  _QuickPickChip(
                    pick: p,
                    selected: value.text == p.label || value.text.startsWith('${p.label} · '),
                    onTap: () => _pick(p.label),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 12),
        CustomTextField(
          controller: controller.noteController,
          hint: 'Or write your own, e.g. Weekly market run',
          maxLines: 3,
          minLines: 2,
          validator: controller.validateNote,
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
      ],
    );
  }
}

class _QuickPickChip extends StatelessWidget {
  const _QuickPickChip({
    required this.pick,
    required this.selected,
    required this.onTap,
  });

  final _QuickPick pick;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? AppTheme.primaryColor.withValues(alpha: 0.14)
            : AppTheme.backgroundColor,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppTheme.primaryColor : AppTheme.dividerColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/finance_categories/${pick.icon}.svg',
                  width: 20,
                  height: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  pick.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppTheme.greenText : AppTheme.textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../theme/app_theme.dart';
import '../../finance/models/finance_group_model.dart';
import '../controllers/add_finance_item_controller.dart';
import 'finance_section_header.dart';

/// Amount field with a currency-code prefix taken from the
/// currently-selected finance group, and whether the money goes out (-)
/// or comes in (+): expenses go out and income comes in unless changed.
class FinanceItemValueField extends GetView<AddFinanceItemController> {
  const FinanceItemValueField({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FinanceSectionHeader(
          icon: Icons.payments_outlined,
          label: 'Value',
        ),
        Obx(() {
          final income = controller.type.value == FinanceGroupType.income;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                _DirectionChip(
                  key: const ValueKey('direction-out'),
                  sign: '-',
                  label: income ? 'Deducted' : 'Spent',
                  selected: !controller.moneyIn,
                  color: AppTheme.accentColor,
                  onTap: () => controller.setMoneyIn(false),
                ),
                const SizedBox(width: 8),
                _DirectionChip(
                  key: const ValueKey('direction-in'),
                  sign: '+',
                  label: income ? 'Received' : 'Cash in',
                  selected: controller.moneyIn,
                  color: AppTheme.incomeColor,
                  onTap: () => controller.setMoneyIn(true),
                ),
              ],
            ),
          );
        }),
        Obx(() {
          final currency = controller.selectedGroup.value?.currency;
          final sign = controller.moneyIn ? '+' : '-';
          final signColor = controller.moneyIn ? AppTheme.incomeColor : AppTheme.accentColor;
          // InputDecorator suppresses any affix (prefixText, prefixIcon,
          // or prefix) whenever the field is empty and unfocused with a
          // hintText set — it shows the hint as a full-width placeholder
          // in that state instead. The only reliable fix is to render the
          // currency code as a plain sibling widget, outside the
          // decoration entirely, inside our own bordered box.
          return TextFormField(
            controller: controller.amountController,
            validator: controller.validateAmount,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],

            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              // border: InputBorder.none,
              // focusedBorder: InputBorder.none,
              // enabledBorder: InputBorder.none,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
              hintText: '0.00',
              hintStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.greyTint1,
              ),
              errorStyle: const TextStyle(fontSize: 11, height: 1.2),
              filled: false,
              prefixIconConstraints: const BoxConstraints(
                // minWidth: 80,
                minHeight: 0,
              ),
              prefixIcon: Container(
                padding: const EdgeInsets.only(left: 12, right: 4),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$sign ', style: TextStyle(color: signColor, fontWeight: FontWeight.w900)),
                      TextSpan(text: currency ?? ''),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.greyColor,
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// One side of the money-out / money-in choice.
class _DirectionChip extends StatelessWidget {
  const _DirectionChip({
    super.key,
    required this.sign,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String sign;
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.14) : AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? color : AppTheme.dividerColor, width: selected ? 1.5 : 1),
          ),
          child: Text(
            '$sign  $label',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: selected ? color : AppTheme.greyColor,
            ),
          ),
        ),
      ),
    );
  }
}

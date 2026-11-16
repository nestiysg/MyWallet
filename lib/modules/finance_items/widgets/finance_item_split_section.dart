import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../finance/models/finance_group_model.dart';
import '../../shared_groups/models/shared_models.dart';
import '../controllers/add_finance_item_controller.dart';
import 'finance_section_header.dart';

/// Shared groups: who paid (or received) it and how it's split: equally
/// among everyone or some people, by percentage, or by exact amounts.
class FinanceItemSplitSection extends GetView<AddFinanceItemController> {
  const FinanceItemSplitSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!controller.isShared) return const SizedBox.shrink();
      final members = controller.sharedMembers;
      final income = controller.type.value == FinanceGroupType.income;
      final currency = controller.selectedGroup.value?.currency ?? '';
      final money = NumberFormat('#,##0.00');
      final preview = controller.splitPreview;
      final remaining = controller.splitRemaining;
      final mode = controller.splitMode.value;
      String nameOf(GroupMember m) => m.id == controller.myId ? 'You' : m.name;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FinanceSectionHeader(icon: Icons.person_outline_rounded, label: income ? 'Received by' : 'Paid by'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in members)
                _Chip(
                  key: ValueKey('paid-by-${m.id}'),
                  label: nameOf(m),
                  selected: controller.paidBy.value == m.id,
                  onTap: () => controller.paidBy.value = m.id,
                ),
            ],
          ),
          const SizedBox(height: 24),
          const FinanceSectionHeader(icon: Icons.call_split_rounded, label: 'Split'),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: AppTheme.backgroundColor, borderRadius: BorderRadius.circular(12)),
            child: Row(
              children: [
                for (final m in SplitMode.values)
                  Expanded(
                    child: InkWell(
                      key: ValueKey('split-${m.name}'),
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => controller.selectSplitMode(m),
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: mode == m ? AppTheme.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: mode == m
                              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 3, offset: const Offset(0, 1))]
                              : null,
                        ),
                        child: Text(
                          m.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: mode == m ? AppTheme.textColor : AppTheme.greyColor,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final m in members)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  if (mode == SplitMode.equal)
                    Checkbox(
                      key: ValueKey('split-in-${m.id}'),
                      value: controller.splitIncluded.contains(m.id),
                      activeColor: AppTheme.primaryColor,
                      visualDensity: VisualDensity.compact,
                      onChanged: (_) => controller.toggleSplitMember(m.id),
                    )
                  else
                    const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nameOf(m),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textColor),
                    ),
                  ),
                  if (mode != SplitMode.equal)
                    SizedBox(
                      width: 92,
                      child: TextField(
                        key: ValueKey('split-value-${m.id}'),
                        controller: controller.splitValueOf(m.id),
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '0',
                          suffixText: mode == SplitMode.percent ? '%' : null,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        ),
                      ),
                    ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 92,
                    child: Text(
                      preview.containsKey(m.id) ? '$currency ${money.format(preview[m.id])}' : '—',
                      textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 13, color: AppTheme.greyColor),
                    ),
                  ),
                ],
              ),
            ),
          if (mode != SplitMode.equal) ...[
            const SizedBox(height: 6),
            Text(
              remaining.abs() < 0.005
                  ? 'Adds up ✓'
                  : mode == SplitMode.percent
                  ? '${remaining > 0 ? 'Left to split' : 'Too much by'}: ${remaining.abs().toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')}%'
                  : '${remaining > 0 ? 'Left to split' : 'Too much by'}: $currency ${money.format(remaining.abs())}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: remaining.abs() < 0.005 ? AppTheme.primaryColor : AppTheme.warningAccent,
              ),
            ),
          ],
        ],
      );
    });
  }
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor.withValues(alpha: 0.14) : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppTheme.primaryColor : AppTheme.dividerColor, width: selected ? 1.5 : 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? AppTheme.primaryColor : AppTheme.textColor,
          ),
        ),
      ),
    );
  }
}

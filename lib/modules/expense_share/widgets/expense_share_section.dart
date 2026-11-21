import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../finance_items/controllers/add_finance_item_controller.dart';
import '../../finance_items/widgets/finance_section_header.dart';
import '../../shared_groups/models/shared_models.dart';
import '../expense_share_form.dart';

/// "Share with others" on a transaction outside shared groups: the people,
/// and how this transaction is split between them. Saving sends a link
/// (with the receipt above) by WhatsApp, SMS or any app on the phone.
class ExpenseShareSection extends GetView<AddFinanceItemController> {
  const ExpenseShareSection({super.key});

  @override
  Widget build(BuildContext context) {
    final form = controller.share;
    return Obx(() {
      final on = form.on.value;
      form.tick.value; // rebuild when a value changes
      final amount = controller.amountValue.value;
      final currency = controller.selectedGroup.value?.currency ?? '';
      final money = NumberFormat('#,##0.00');
      final mode = form.mode.value;
      final withValues = mode != SplitMode.equal;
      final remaining = form.remaining(amount);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FinanceSectionHeader(icon: Icons.ios_share_rounded, label: 'Share'),
          Material(
            color: AppTheme.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: AppTheme.dividerColor),
            ),
            child: SwitchListTile.adaptive(
              key: const ValueKey('share-switch'),
              value: on,
              onChanged: form.toggle,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
              title: Text(
                'Share with others',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textColor),
              ),
              subtitle: Text(
                on
                    ? 'Saving sends a link with each person’s share and the receipt.'
                    : 'Split this with friends and send a link by WhatsApp, SMS or any app.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.greyColor),
              ),
            ),
          ),
          if (on) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppTheme.backgroundColor, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  for (final m in SplitMode.values)
                    Expanded(
                      child: InkWell(
                        key: ValueKey('share-${m.name}'),
                        borderRadius: BorderRadius.circular(9),
                        onTap: () => form.selectMode(m),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: mode == m ? AppTheme.primaryColor : Colors.transparent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            m.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: mode == m ? Colors.white : AppTheme.textColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _PersonRow(
              rowKey: 'share-me',
              leading: Checkbox(
                key: const ValueKey('share-me'),
                value: form.includeMe.value,
                onChanged: (v) {
                  form.includeMe.value = v ?? true;
                  form.tick.value++;
                },
              ),
              name: Text('You', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textColor)),
              value: withValues && form.includeMe.value ? form.myValue : null,
              valueKey: 'share-value-me',
              suffix: mode == SplitMode.percent ? '%' : null,
              prefix: mode == SplitMode.exact ? currency : null,
              portion: form.includeMe.value ? '$currency ${money.format(form.portion(amount, form.myValue))}' : 'Not sharing',
            ),
            for (final (i, p) in form.people.indexed)
              _PersonRow(
                key: ObjectKey(p),
                rowKey: 'share-person-$i',
                leading: IconButton(
                  key: ValueKey('share-remove-$i'),
                  tooltip: 'Remove',
                  icon: Icon(Icons.remove_circle_outline_rounded, color: AppTheme.accentColor),
                  onPressed: () => form.removePerson(p),
                ),
                name: TextField(
                  key: ValueKey('share-name-$i'),
                  controller: p.name,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 40,
                  decoration: const InputDecoration(hintText: 'Name', counterText: '', isDense: true),
                ),
                value: withValues ? p.value : null,
                valueKey: 'share-value-$i',
                suffix: mode == SplitMode.percent ? '%' : null,
                prefix: mode == SplitMode.exact ? currency : null,
                portion: '$currency ${money.format(form.portion(amount, p.value))}',
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (form.people.length < ExpenseShareForm.maxPeople - 1)
                  ActionChip(
                    key: const ValueKey('share-add'),
                    avatar: Icon(Icons.person_add_alt_1_rounded, size: 18, color: AppTheme.primaryColor),
                    label: const Text('Add person'),
                    onPressed: () => form.addPerson(),
                  ),
                for (final n in form.recentNames)
                  ActionChip(
                    key: ValueKey('share-recent-$n'),
                    label: Text(n),
                    onPressed: () {
                      final empty = form.people.where((p) => p.name.text.trim().isEmpty);
                      if (empty.isNotEmpty) {
                        empty.first.name.text = n;
                        form.tick.value++;
                      } else {
                        form.addPerson(n);
                      }
                    },
                  ),
              ],
            ),
            if (withValues) ...[
              const SizedBox(height: 8),
              Text(
                remaining.abs() < 0.005
                    ? 'Adds up ✓'
                    : mode == SplitMode.percent
                    ? '${remaining > 0 ? 'Left to split' : 'Too much'}: ${remaining.abs().toStringAsFixed(remaining.abs() % 1 == 0 ? 0 : 2)}%'
                    : '${remaining > 0 ? 'Left to split' : 'Too much'}: $currency ${money.format(remaining.abs())}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: remaining.abs() < 0.005 ? AppTheme.greenText : AppTheme.accentColor,
                ),
              ),
            ],
            const SizedBox(height: 4),
          ],
        ],
      );
    });
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    super.key,
    required this.rowKey,
    required this.leading,
    required this.name,
    required this.value,
    required this.valueKey,
    required this.portion,
    this.suffix,
    this.prefix,
  });

  final String rowKey;
  final Widget leading;
  final Widget name;
  final TextEditingController? value;
  final String valueKey;
  final String portion;
  final String? suffix;
  final String? prefix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 44, child: Center(child: leading)),
          Expanded(child: name),
          const SizedBox(width: 8),
          if (value != null)
            SizedBox(
              width: 92,
              child: TextField(
                key: ValueKey(valueKey),
                controller: value,
                textAlign: TextAlign.end,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '0',
                  suffixText: suffix,
                  prefixText: prefix == null ? null : '$prefix ',
                ),
              ),
            )
          else
            Text(portion, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.greyColor)),
        ],
      ),
    );
  }
}

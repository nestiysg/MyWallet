import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/custom_textfield.dart';
import '../../../theme/app_theme.dart';
import '../controllers/add_finance_item_controller.dart';
import '../services/quick_labels_service.dart';
import 'finance_section_header.dart';
import 'quick_labels_sheet.dart';

/// Required free-text note field ("What was this for?"), with quick
/// picks above it for the most common ones.
class FinanceItemInfoField extends GetView<AddFinanceItemController> {
  const FinanceItemInfoField({super.key});

  // Tapping a pick writes it in; tapping it again clears it. Anything
  // typed after a pick (e.g. "Dining · team lunch") is kept when
  // switching to another pick.
  QuickLabelsService get _labels => Get.isRegistered<QuickLabelsService>()
      ? Get.find<QuickLabelsService>()
      : Get.put(QuickLabelsService().init(), permanent: true);

  void _pick(String label) {
    final text = controller.noteController.text;
    String? current;
    for (final p in [..._labels.expenses, ..._labels.income]) {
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

  // What's typed (when it isn't a label already), offered as the new label's name.
  static String _suggestion(String text, List<QuickLabel> picks) {
    final t = text.trim();
    if (t.isEmpty || t.length > QuickLabelsService.maxLength) return '';
    if (picks.any((p) => t == p.label || t.startsWith('${p.label} · '))) return '';
    return t;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: FinanceSectionHeader(icon: Icons.notes_rounded, label: 'Info')),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                key: const ValueKey('edit-labels'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => QuickLabelsSheet.edit(controller.type.value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tune_rounded, size: 16, color: AppTheme.primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        'Edit labels',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.greenText),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        Obx(() {
          final type = controller.type.value;
          final picks = _labels.of(type).toList();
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
                _AddLabelChip(
                  onTap: () async {
                    final added = await QuickLabelsSheet.add(type, suggestion: _suggestion(value.text, picks));
                    if (added != null) _pick(added.label);
                  },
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

  final QuickLabel pick;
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

class _AddLabelChip extends StatelessWidget {
  const _AddLabelChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add your own label',
      child: Material(
        color: AppTheme.backgroundColor,
        shape: StadiumBorder(side: BorderSide(color: AppTheme.primaryColor.withValues(alpha: 0.6))),
        child: InkWell(
          key: const ValueKey('add-label'),
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 18, color: AppTheme.primaryColor),
                const SizedBox(width: 4),
                Text(
                  'Add',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.greenText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

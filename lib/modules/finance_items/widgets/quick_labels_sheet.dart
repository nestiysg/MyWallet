import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../../theme/app_theme.dart';
import '../../finance/models/finance_category.dart';
import '../../finance/models/finance_group_model.dart';
import '../services/quick_labels_service.dart';

/// Edit the quick labels (remove, reorder, add, reset) and make new ones.
class QuickLabelsSheet {
  QuickLabelsSheet._();

  static QuickLabelsService get _service => Get.find<QuickLabelsService>();

  /// The [type]'s labels: drag to reorder, remove, add your own.
  static Future<void> edit(FinanceGroupType type) =>
      Get.bottomSheet<void>(_EditLabelsSheet(type: type), isScrollControlled: true);

  /// Makes a new label for [type]; returns it once added.
  static Future<QuickLabel?> add(FinanceGroupType type, {String suggestion = ''}) async {
    if (_service.of(type).length >= QuickLabelsService.maxLabels) {
      customSnackBar(
        text: 'You can keep up to ${QuickLabelsService.maxLabels} labels. Remove one first.',
        type: SnackBarType.error,
      );
      return null;
    }
    return Get.bottomSheet<QuickLabel>(
      _NewLabelSheet(type: type, suggestion: suggestion),
      isScrollControlled: true,
    );
  }
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

class _EditLabelsSheet extends StatelessWidget {
  const _EditLabelsSheet({required this.type});

  final FinanceGroupType type;

  QuickLabelsService get _service => Get.find<QuickLabelsService>();

  @override
  Widget build(BuildContext context) {
    final isIncome = type == FinanceGroupType.income;
    return _SheetFrame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isIncome ? 'Income labels' : 'Expense labels',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textColor),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap a label when adding a transaction to fill in its info. '
              'Drag to reorder, remove the ones you don’t use, or add your own.',
              style: TextStyle(fontSize: 13, color: AppTheme.greyColor),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: Obx(() {
                final labels = _service.of(type).toList();
                if (labels.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text('No labels. Add your own below.', style: TextStyle(color: AppTheme.greyColor)),
                  );
                }
                return ReorderableListView.builder(
                  shrinkWrap: true,
                  buildDefaultDragHandles: false,
                  itemCount: labels.length,
                  onReorderItem: (from, to) {
                    final list = [...labels];
                    list.insert(to, list.removeAt(from));
                    _service.save(type, list);
                  },
                  itemBuilder: (context, i) {
                    final l = labels[i];
                    return Container(
                      key: ValueKey('label-row-${l.label}'),
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.dividerColor),
                      ),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.drag_indicator_rounded, color: AppTheme.greyColor),
                            ),
                          ),
                          SvgPicture.asset('assets/finance_categories/${l.icon}.svg', width: 22, height: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l.label,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textColor),
                            ),
                          ),
                          IconButton(
                            key: ValueKey('remove-label-${l.label}'),
                            tooltip: 'Remove',
                            icon: Icon(Icons.remove_circle_outline_rounded, color: AppTheme.accentColor),
                            onPressed: () => _service.save(type, [...labels]..removeAt(i)),
                          ),
                        ],
                      ),
                    );
                  },
                );
              }),
            ),
            const SizedBox(height: 12),
            CustomButton(
              key: const ValueKey('new-label-button'),
              label: 'Add a label',
              onPressed: () => QuickLabelsSheet.add(type),
            ),
            Center(
              child: TextButton(
                key: const ValueKey('reset-labels'),
                onPressed: () async {
                  final ok = await Get.dialog<bool>(
                    AlertDialog(
                      title: const Text('Reset labels'),
                      content: const Text('Go back to the original labels? Your own labels are removed.'),
                      actions: [
                        TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
                        TextButton(
                          key: const ValueKey('reset-confirm'),
                          onPressed: () => Get.back(result: true),
                          child: const Text('Reset'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) await _service.resetToDefaults(type);
                },
                child: const Text('Reset to the original labels'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewLabelSheet extends StatefulWidget {
  const _NewLabelSheet({required this.type, required this.suggestion});

  final FinanceGroupType type;
  final String suggestion;

  @override
  State<_NewLabelSheet> createState() => _NewLabelSheetState();
}

class _NewLabelSheetState extends State<_NewLabelSheet> {
  late final _name = TextEditingController(text: widget.suggestion);
  String _icon = 'wallet';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) {
      setState(() => _error = 'Give the label a name.');
      return;
    }
    if (name.contains(' · ')) {
      setState(() => _error = 'A label can’t contain “ · ”.');
      return;
    }
    final label = QuickLabel(name, _icon);
    final added = await Get.find<QuickLabelsService>().add(widget.type, label);
    if (!added) {
      setState(() => _error = 'You already have “$name”.');
      return;
    }
    Get.back(result: label);
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New label', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textColor)),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('label-name'),
              controller: _name,
              autofocus: widget.suggestion.isEmpty,
              maxLength: QuickLabelsService.maxLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: 'e.g. Kopi, Pet food, Parking', errorText: _error),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            Text('Icon', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textColor)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in kFinanceCategories)
                  Semantics(
                    button: true,
                    selected: c.id == _icon,
                    label: c.label,
                    child: InkWell(
                      key: ValueKey('icon-${c.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _icon = c.id),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: c.id == _icon ? AppTheme.primaryColor.withValues(alpha: 0.14) : AppTheme.backgroundColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: c.id == _icon ? AppTheme.primaryColor : AppTheme.dividerColor,
                            width: c.id == _icon ? 1.5 : 1,
                          ),
                        ),
                        child: Center(child: SvgPicture.asset(c.assetPath, width: 26, height: 26)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            CustomButton(key: const ValueKey('label-save'), label: 'Add label', onPressed: _save),
          ],
        ),
      ),
    );
  }
}

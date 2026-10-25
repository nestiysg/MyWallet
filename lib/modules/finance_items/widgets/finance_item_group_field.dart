import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/app_theme.dart';
import '../../finance/models/finance_category.dart';
import '../../finance/models/finance_group_model.dart';
import '../controllers/add_finance_item_controller.dart';
import 'finance_section_header.dart';

/// Group picker — a grid of the selected type's groups, each with its
/// icon and name; tap one to choose it.
class FinanceItemGroupField extends GetView<AddFinanceItemController> {
  const FinanceItemGroupField({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FinanceSectionHeader(
          icon: Icons.account_tree_outlined,
          label: 'Group',
        ),
        Obx(() {
          if (controller.isFetchingGroups.value && controller.groups.isEmpty) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }
          final groups = controller.filteredGroups;
          final isExpenses = controller.type.value == FinanceGroupType.expenses;
          if (groups.isEmpty) return _NoGroups(isExpenses: isExpenses);
          final selected = controller.selectedGroup.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = 10.0;
                  final columns = constraints.maxWidth >= 480 ? 4 : 3;
                  final tileWidth =
                      (constraints.maxWidth - spacing * (columns - 1)) /
                      columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final g in groups)
                        SizedBox(
                          width: tileWidth,
                          child: _GroupTile(
                            group: g,
                            selected: g.id == selected?.id,
                            onTap: () => controller.onGroupChanged(g),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (controller.isGroupError.value)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'Please choose a group',
                    style: TextStyle(fontSize: 12, color: AppTheme.dangerText),
                  ),
                ),
            ],
          );
        }),
      ],
    );
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({
    required this.group,
    required this.selected,
    required this.onTap,
  });

  final FinanceGroupModel group;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = FinanceCategory.fromId(group.iconId);
    return Semantics(
      button: true,
      selected: selected,
      label: group.name,
      child: Material(
        color: selected
            ? AppTheme.primaryColor.withValues(alpha: 0.12)
            : AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? AppTheme.primaryColor : AppTheme.dividerColor,
                width: selected ? 2 : 1,
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(width: double.infinity),
                    Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppTheme.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: category != null
                          ? SvgPicture.asset(category.assetPath)
                          : Icon(
                              Icons.account_balance_wallet_outlined,
                              color: AppTheme.primaryColor,
                              size: 22,
                            ),
                    ),
                    const SizedBox(height: 8),
                    // Room for two lines, so every tile is the same height.
                    SizedBox(
                      height: 30,
                      child: Center(
                        child: Text(
                          group.name,
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.2,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: AppTheme.textColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (selected)
                  Positioned(
                    top: -6,
                    right: -2,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 12,
                        color: Colors.white,
                      ),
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

/// No group of this type yet: a shortcut to create one.
class _NoGroups extends StatelessWidget {
  const _NoGroups({required this.isExpenses});

  final bool isExpenses;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Column(
        children: [
          Text(
            isExpenses ? 'No expense groups yet' : 'No income groups yet',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Get.toNamed(
              Routes.CREATE_FINANCE_GROUP,
              arguments: isExpenses
                  ? FinanceGroupType.expenses
                  : FinanceGroupType.income,
            )?.then((_) => Get.find<AddFinanceItemController>().reloadGroups()),
            icon: const Icon(Icons.create_new_folder_outlined, size: 18),
            label: const Text('Create a group'),
          ),
        ],
      ),
    );
  }
}

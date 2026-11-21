import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../../theme/theme.dart';
import '../controllers/finance_controller.dart';
import '../models/finance_group_model.dart';
import '../widgets/finance_alert_card.dart';
import '../widgets/finance_groups_section.dart';
import '../widgets/finance_period_nav_strip.dart';
import '../widgets/finance_period_selector.dart';
import '../../../shared/widgets/nestiy.dart';
import '../../shared_groups/widgets/join_group_sheet.dart';
import '../../owed/owed_sheet.dart';

/// The Expenses or Income tab: the period, then that type's groups.
class FinancePage extends GetView<FinanceController> {
  const FinancePage({super.key, required this.type});

  final FinanceGroupType type;

  bool get _isExpenses => type == FinanceGroupType.expenses;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => controller.fetchFinanceData(reload: true),
      color: AppTheme.primaryColor,
      child: Padding(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/images/logo.svg',
                            height: 24,
                            width: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isExpenses ? 'Expenses' : 'Income',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textColor,
                          ),
                        ),
                      ),
                      // Expenses: what you owe others; Income: what others owe you.
                      _OwedButton(owe: _isExpenses),
                      const SizedBox(width: 8),
                      _HeaderIconButton(
                        key: const ValueKey('join-shared-group'),
                        icon: Icons.group_add_outlined,
                        tooltip: 'Join a shared group',
                        onTap: () => JoinGroupSheet.show(),
                      ),
                      const SizedBox(width: 8),
                      _HeaderIconButton(
                        icon: Icons.create_new_folder_outlined,
                        tooltip: _isExpenses ? 'New group' : 'New income group',
                        onTap: () => Get.toNamed(
                          Routes.CREATE_FINANCE_GROUP,
                          arguments: type,
                        ),
                      ),
                    ],
                  ),
                ),

                const FinancePeriodSelector(),
                const FinancePeriodNavStrip(),
                const SizedBox(height: 8),
                NestiyTip(
                  id: _isExpenses ? 'finance_groups' : 'income_groups',
                  pose: NestiyPose.pointing,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  message: _isExpenses
                      ? 'Each group is a budget for your spending. Tap a group to add '
                            'transactions. Press and hold a group to drag it into your own order.'
                      : 'Each group is a target for your income, like Salary. Tap a group to '
                            'add what you receive. Press and hold a group to reorder.',
                ),

                // Alert Card (over-budget expenses only)
                if (_isExpenses)
                  Obx(
                    () => FinanceAlertCard(
                      overLimitSummaries: controller.overLimitSummaries,
                    ),
                  ),

                // Groups Section (shimmer / empty / list)
                Obx(() {
                  final summaries = controller.summariesOf(type);
                  final closedCount = controller.closedCountOf(type);
                  final showShimmer =
                      controller.isLoading.value &&
                      controller.groupSummaries.isEmpty;

                  if (showShimmer) {
                    return const FinanceGroupsSectionShimmer();
                  }

                  if (summaries.isEmpty && closedCount == 0) {
                    return _FinanceEmptyState(isExpenses: _isExpenses);
                  }

                  return FinanceGroupsSection(
                    summaries: summaries,
                    onDeleteGroup: controller.deleteGroup,
                    onLeaveGroup: controller.leaveGroup,
                    onReorder: (from, to) =>
                        controller.reorderVisible(summaries, from, to),
                    closedCount: closedCount,
                    showClosed: controller.showClosed.value,
                    onToggleShowClosed: controller.toggleShowClosed,
                  );
                }),

                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FinanceEmptyState extends StatelessWidget {
  const _FinanceEmptyState({required this.isExpenses});

  final bool isExpenses;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: NestiyMessage(
        pose: NestiyPose.sleeping,
        title: isExpenses ? 'No budgets yet' : 'No income groups yet',
        message: isExpenses
            ? 'Tap the folder icon at the top to create a budget for your spending, '
                  'like Food or Transport.'
            : 'Tap the folder icon at the top to create an income group, like Salary.',
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({super.key, required this.icon, required this.onTap, this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Icon(icon, color: AppTheme.primaryColor, size: 22),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// "Owe" on the Expenses tab, "Owed" on the Income tab.
class _OwedButton extends StatelessWidget {
  const _OwedButton({required this.owe});

  final bool owe;

  @override
  Widget build(BuildContext context) {
    final color = owe ? AppTheme.accentColor : AppTheme.incomeColor;
    return InkWell(
      key: ValueKey(owe ? 'owe-button' : 'owed-button'),
      onTap: () => OwedSheet.show(owe: owe),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(owe ? Icons.call_made_rounded : Icons.call_received_rounded, color: color, size: 18),
            const SizedBox(width: 4),
            Text(owe ? 'Owe' : 'Owed', style: TextStyle(fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../routes/app_routes.dart';
import '../../../shared/widgets/custom_app_bar.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../theme/app_theme.dart';
import '../../finance/models/finance_group_model.dart';
import '../controllers/finance_items_controller.dart';
import '../models/finance_item_model.dart';
import '../models/upcoming_entry.dart';
import '../../../shared/widgets/glass_background.dart';
import '../widgets/carry_forward_card.dart';
import '../widgets/finance_budget_banner.dart';
import '../widgets/finance_item_row.dart';
import '../widgets/finance_item_search_field.dart';
import '../widgets/finance_items_empty_state.dart';
import '../widgets/recurring_delete_dialog.dart';
import '../widgets/upcoming_item_row.dart';
import '../../shared_groups/widgets/shared_balance_card.dart';
import '../../../shared/widgets/nestiy.dart';

class FinanceItemsListPage extends GetView<FinanceItemsController> {
  const FinanceItemsListPage({super.key});

  String _titleFor(FinanceItemModel item) =>
      (item.note ?? '').trim().isNotEmpty ? item.note!.trim() : (item.groupName.isNotEmpty ? item.groupName : 'Transaction');

  Future<bool> _confirmSimpleDelete(
    BuildContext context,
    FinanceItemModel item,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text(
          'Are you sure you want to delete "${_titleFor(item)}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (result == true) {
      await controller.deleteItem(item);
      return true;
    }
    return false;
  }

  Future<bool> _confirmDelete(BuildContext context, FinanceItemModel item) async {
    if (!item.isRecurring || item.recurringRuleId == null) {
      return _confirmSimpleDelete(context, item);
    }

    final scope = await RecurringDeleteDialog.show(context, _titleFor(item));
    if (scope == null) return false;

    await controller.deleteItem(
      item,
      stopRecurring: scope == RecurringDeleteScope.thisAndFuture,
    );
    return true;
  }

  // In a shared group: who paid (or the payment) and this user's share.
  String? _sharedDetail(FinanceItemModel item) {
    final money = NumberFormat('#,##0.00');
    final link = item.linkShare;
    if (link != null) {
      return 'Shared · your share ${item.currency} ${money.format(link.myAmount)}'
          '${link.othersOwe > 0 ? ' · owed ${item.currency} ${money.format(link.othersOwe)}' : ''}';
    }
    if (!(controller.group.value?.shared ?? false)) return null;
    if (item.isSettlement) {
      final to = item.splits.isEmpty ? null : item.splits.first.userId;
      return '${controller.nameOf(item.paidBy)} paid ${controller.nameOf(to)}';
    }
    final income = controller.group.value?.type == FinanceGroupType.income;
    final share = item.myShare ?? 0;
    return '${income ? 'Received by' : 'Paid by'} ${controller.nameOf(item.paidBy)}'
        '${share == 0 ? ' · not in your share' : ' · your share ${item.currency} ${money.format(share.abs())}'}';
  }

  Widget _deletableRow(BuildContext context, FinanceItemModel item) {
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context, item),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white, size: 28),
      ),
      child: FinanceItemRow(
        item: item,
        onTap: () => controller.onItemTap(item),
        detail: _sharedDetail(item),
        // Outside shared groups, any transaction can be shared by link.
        onShare: (controller.group.value?.shared ?? false) || item.isSettlement ? null : () => controller.onItemShare(item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Obx(() {
            // A shared group: its people (the owner edits it from there).
            if (controller.group.value?.shared ?? false) {
              return CustomAppBar(
                leadingIcon: Icons.arrow_back,
                title: controller.group.value?.name ?? controller.groupName,
                leadingOnTap: () => Get.back(),
                actionIcon: Icons.group_rounded,
                actionOnTap: controller.openMembers,
              );
            }
            return CustomAppBar(
              leadingIcon: Icons.arrow_back,
              title: controller.group.value?.name ?? controller.groupName,
              leadingOnTap: () => Get.back(),
              actionIcon: Icons.edit_outlined,
              actionOnTap: controller.onEditGroupTap,
              secondaryActionIcon: Icons.event_repeat_outlined,
              secondaryActionOnTap: () => Get.toNamed(
                Routes.RECURRING_RULES,
                arguments: {
                  'groupId': controller.groupId,
                  'groupName':
                      controller.group.value?.name ?? controller.groupName,
                },
              ),
            );
          }),
        ),
        floatingActionButton: AddFab(
          onPressed: controller.onAddItemTap,
          tooltip: 'Add transaction',
        ),
        body: GlassBackground(
          child: Column(
          children: [
            FinanceItemSearchField(
              controller: controller.searchController,
              onSubmitted: (_) => controller.onSearchTap(),
            ),
            // The tip, budget and a shared group's balances scroll on their
            // own when they're taller than half the screen (many members).
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const NestiyTip(
                      id: 'finance_items',
                      margin: EdgeInsets.fromLTRB(16, 0, 16, 8),
                      message:
                          'Each day starts with its total. Tap a transaction to edit it, or swipe '
                          'left to delete. The repeat icon at the top lists your recurring ones.',
                    ),
                    const CarryForwardCard(),
                    const FinanceBudgetBanner(),
                    Obx(() {
                      final details = controller.shared.value;
                      if (details == null || !(controller.group.value?.shared ?? false)) return const SizedBox.shrink();
                      return SharedBalanceCard(
                        details: details,
                        myId: controller.myId,
                        onSettleUp: controller.openSettleUp,
                        onMembers: controller.openMembers,
                      );
                    }),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                final upcomingEntries = controller.upcomingEntries;
                final items = controller.items;
                final isExpense =
                    controller.group.value?.type != FinanceGroupType.income;

                if (items.isEmpty && upcomingEntries.isEmpty) {
                  return FinanceItemsEmptyState(
                    isSearchFiltered: controller.searchQuery.value.isNotEmpty,
                  );
                }

                // Newest-first transactions with each day's total above
                // that day's rows. Search results are sorted by note or
                // code instead of date, so they stay a plain list.
                final current = controller.searchQuery.value.isEmpty
                    ? _withDayTotals(items)
                    : <Object>[...items];
                // Coming transactions get the same daily totals, soonest
                // day first; each day moves down into the list above as
                // it arrives.
                final upcoming = _upcomingWithDayTotals(
                  upcomingEntries,
                  currency: controller.group.value?.currency ?? '',
                  isExpense: isExpense,
                );

                // Every row in order: labels, day totals and transactions
                // (in glass cards, one per day), then "load more".
                final showSectionLabels = upcoming.isNotEmpty && items.isNotEmpty;
                final rows = <Object>[
                  if (upcoming.isNotEmpty) const _SectionLabel('Upcoming'),
                  ...upcoming,
                  if (showSectionLabels) const _SectionLabel('Current'),
                  ...current,
                  if (controller.hasMore.value) const _LoadMore(),
                ];
                bool inCard(int k) => k >= 0 && k < rows.length && _isCardRow(rows[k]);

                return RefreshIndicator(
                  onRefresh: controller.refresh,
                  color: AppTheme.primaryColor,
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: rows.length,
                    // A line between two transactions of the same card.
                    separatorBuilder: (context, index) => inCard(index) && inCard(index + 1)
                        ? _CardDivider()
                        : const SizedBox.shrink(),
                    itemBuilder: (context, index) {
                      final row = rows[index];
                      if (row is _SectionLabel) return row;
                      if (row is _DayTotal) return _DayTotalRow(row);
                      if (row is _LoadMore) {
                        controller.loadMore();
                        return Padding(
                          padding: const EdgeInsets.all(16),
                          child: Center(
                            child: Obx(
                              () => controller.isLoadingMore.value
                                  ? const CircularProgressIndicator()
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        );
                      }
                      final Widget child = switch (row) {
                        FinanceItemModel item => _deletableRow(context, item),
                        UpcomingEntryItem(item: final item) => _deletableRow(context, item),
                        UpcomingEntryOccurrence(occurrence: final occurrence) =>
                          UpcomingItemRow(occurrence: occurrence),
                        _ => const SizedBox.shrink(),
                      };
                      return _GlassRow(first: !inCard(index - 1), last: !inCard(index + 1), child: child);
                    },
                  ),
                );
              }),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

bool _isCardRow(Object row) =>
    row is FinanceItemModel || row is UpcomingEntryItem || row is UpcomingEntryOccurrence;

class _LoadMore {
  const _LoadMore();
}

/// A transaction in its day's glass card (owner's glassy look, Dec 2026):
/// the card's top corners on the day's first row, its bottom corners and
/// shadow on the last.
class _GlassRow extends StatelessWidget {
  const _GlassRow({required this.first, required this.last, required this.child});

  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(20);
    final radius = BorderRadius.vertical(top: first ? r : Radius.zero, bottom: last ? r : Radius.zero);
    return Container(
      margin: EdgeInsets.fromLTRB(16, 0, 16, last ? 6 : 0),
      decoration: BoxDecoration(
        color: AppTheme.glassRow,
        borderRadius: radius,
        boxShadow: last
            ? [
                BoxShadow(
                  color: AppTheme.isDark ? Colors.black.withValues(alpha: 0.3) : const Color(0xFF1E5032).withValues(alpha: 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ClipRRect(borderRadius: radius, child: child),
    );
  }
}

class _CardDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    color: AppTheme.glassRow,
    child: Divider(height: 1, indent: 14, endIndent: 14, color: AppTheme.dividerColor.withValues(alpha: 0.6)),
  );
}

/// Inserts a [_DayTotal] before the first transaction of each day.
/// Totals cover the transactions loaded so far; the last day on the
/// screen grows as more pages load.
List<Object> _withDayTotals(List<FinanceItemModel> items) {
  final rows = <Object>[];
  _DayTotal? day;
  for (final item in items) {
    final date = DateUtils.dateOnly(item.date);
    if (day == null || day.date != date) {
      day = _DayTotal(
        date: date,
        currency: item.currency,
        isExpense: item.type == FinanceGroupType.expenses,
      );
      rows.add(day);
    }
    // payments between members aren't spending
    // Your own portion of a transaction shared by link.
    if (!item.isSettlement) day.total += item.myAmount;
    rows.add(item);
  }
  return rows;
}

/// The same for the "Upcoming" rows: real future-dated transactions
/// and recurring ones still to come, which are already sorted by date.
List<Object> _upcomingWithDayTotals(
  List<UpcomingEntry> entries, {
  required String currency,
  required bool isExpense,
}) {
  final rows = <Object>[];
  _DayTotal? day;
  for (final entry in entries) {
    final date = DateUtils.dateOnly(entry.date);
    if (day == null || day.date != date) {
      day = _DayTotal(date: date, currency: currency, isExpense: isExpense);
      rows.add(day);
    }
    day.total += switch (entry) {
      UpcomingEntryItem(item: final item) => item.amount,
      UpcomingEntryOccurrence(occurrence: final occurrence) => occurrence.amount,
    };
    rows.add(entry);
  }
  return rows;
}

class _DayTotal {
  _DayTotal({required this.date, required this.currency, required this.isExpense});

  final DateTime date;
  final String currency;
  final bool isExpense;
  double total = 0;
}

/// The day's date and total, above that day's transactions.
class _DayTotalRow extends StatelessWidget {
  const _DayTotalRow(this.day);

  final _DayTotal day;

  static final _dateFormat = DateFormat('EEE, d MMM yyyy');
  static final _amountFormat = NumberFormat('#,##0.00');

  String get _label {
    final today = DateUtils.dateOnly(DateTime.now());
    if (day.date == today) return 'Today';
    if (day.date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    if (day.date == today.add(const Duration(days: 1))) return 'Tomorrow';
    return _dateFormat.format(day.date);
  }

  @override
  Widget build(BuildContext context) {
    final color = day.isExpense ? AppTheme.accentColor : AppTheme.incomeColor;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.greyColor,
              ),
            ),
          ),
          // Stands out more than each transaction's own amount below it.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${day.isExpense ? 'Spent' : 'Received'} '
              '${day.currency} ${_amountFormat.format(day.total)}',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small "Upcoming" / "Current" label separating the two groups of
/// rows in the item details list — only shown when both are present.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: AppTheme.greyColor,
        ),
      ),
    );
  }
}

import 'finance_group_model.dart';

/// A [FinanceGroupModel] paired with its computed spend for the
/// currently-selected period. Not persisted — recomputed on every
/// fetch by [FinanceController].
class FinanceGroupSummary {
  final FinanceGroupModel group;
  final double spent;
  // group.limitAmount rescaled to the currently-selected reporting
  // period (see FinanceGroupModel.scaledLimitAmount).
  final double scaledLimit;
  // What this group is judged against, and what was spent against it.
  // Normally spent/scaledLimit. For a budget that never resets, all of
  // the group's spending against its whole limit.
  final double budgetSpent;
  final double budgetLimit;
  // The viewed period is shorter than the group's budget (a monthly
  // budget viewed by week): scaledLimit is only a share of the real
  // budget, a "virtual" budget that can warn but never alarm.
  final bool isVirtual;
  // budgetSpent is all of the group's spending (a budget that never resets).
  final bool isAllTime;

  FinanceGroupSummary({
    required this.group,
    required this.spent,
    required this.scaledLimit,
    this.isVirtual = false,
    double? allTimeSpent,
  }) : budgetSpent = allTimeSpent ?? spent,
       budgetLimit = allTimeSpent == null ? scaledLimit : group.limitAmount,
       isAllTime = allTimeSpent != null;

  /// Share of the budget used at which a group starts showing a warning.
  static const warningShare = 0.9;

  bool get isExpense => group.type == FinanceGroupType.expenses;

  bool get hasLimit => scaledLimit > 0;

  bool get hasBudget => budgetLimit > 0;

  /// Over a real budget: the only case that raises an over-budget alarm.
  /// Not for a virtual budget, and never for income, where going over
  /// the target is good.
  bool get isOverBudget =>
      isExpense && hasBudget && !isVirtual && budgetSpent > budgetLimit;

  /// Spent more than the budget shown, real or virtual.
  bool get isOver => hasBudget && budgetSpent > budgetLimit;

  /// A warning sign without an alarm: 90% of the budget used, or a
  /// virtual budget gone over.
  bool get needsWarning =>
      isExpense &&
      !isOverBudget &&
      hasBudget &&
      budgetSpent >= budgetLimit * warningShare;

  double get diff => (budgetSpent - budgetLimit).abs();

  /// 0..1, clamped, for the progress bar. Neutral groups with no
  /// limit set are always shown as "full" but not flagged over.
  double get progress =>
      hasBudget ? (budgetSpent / budgetLimit).clamp(0, 1).toDouble() : 1.0;
}

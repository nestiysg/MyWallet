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
  // Still to come in the viewed period: recurring transactions due and
  // ones added ahead. Counted against the budget like what's spent.
  final double upcoming;
  // A shared group: this user's portion of [spent] (the whole group's).
  final double? myShare;

  /// This period's balance carried forward to the next one (+ left over,
  /// − overspend), and that next period's short name ("Dec"): shown on a
  /// past period's tile (CarryForwardService).
  final double? carriedOut;
  final String? carriedTo;

  FinanceGroupSummary({
    required this.group,
    required this.spent,
    required this.scaledLimit,
    this.isVirtual = false,
    this.upcoming = 0,
    this.myShare,
    this.carriedOut,
    this.carriedTo,
    double? allTimeSpent,
  }) : budgetSpent = allTimeSpent ?? spent,
       budgetLimit = allTimeSpent == null ? scaledLimit : group.limitAmount,
       isAllTime = allTimeSpent != null;

  /// Share of the budget used at which a group starts showing a warning.
  static const warningShare = 0.9;

  bool get isExpense => group.type == FinanceGroupType.expenses;

  /// What counts in this user's own totals: their portion in a shared group.
  double get personalSpent => myShare ?? spent;

  bool get hasLimit => scaledLimit > 0;

  bool get hasBudget => budgetLimit > 0;

  /// Spent plus what's still to come this period, against the budget.
  double get totalSpent => budgetSpent + upcoming;

  /// Spent more than the budget shown, real or virtual (counting what's
  /// still to come).
  bool get isOver => hasBudget && totalSpent > budgetLimit;

  /// Over a real budget: the only case that raises an over-budget alarm.
  /// Not for a virtual budget, and never for income, where going over
  /// the target is good.
  bool get isOverBudget => isExpense && !isVirtual && !group.closed && isOver;

  /// A warning sign without an alarm: a virtual budget gone over, or 90%
  /// of a real budget used.
  bool get needsWarning =>
      isExpense &&
      hasBudget &&
      !group.closed &&
      !isOverBudget &&
      totalSpent >= budgetLimit * warningShare;

  double get diff => (totalSpent - budgetLimit).abs();

  /// 0..1, clamped, for the progress bar. Neutral groups with no
  /// limit set are always shown as "full" but not flagged over.
  double get progress =>
      hasBudget ? (totalSpent / budgetLimit).clamp(0, 1).toDouble() : 1.0;
}

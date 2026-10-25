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
  // The real budget this group is judged against, and what was spent
  // against it. Same as spent/scaledLimit when the viewed period holds
  // whole budget cycles. When it is shorter (a yearly budget viewed by
  // month), these are the whole budget cycle around the viewed period;
  // for a budget that never resets, all of the group's spending.
  final double budgetSpent;
  final double budgetLimit;
  // False when budgetSpent/budgetLimit are a longer budget than the
  // viewed period (see above).
  final bool isWholeBudget;

  const FinanceGroupSummary({
    required this.group,
    required this.spent,
    required this.scaledLimit,
    double? budgetSpent,
    double? budgetLimit,
  }) : budgetSpent = budgetSpent ?? spent,
       budgetLimit = budgetLimit ?? scaledLimit,
       isWholeBudget = budgetLimit == null;

  /// Share of the budget used at which a group starts showing a warning.
  static const warningShare = 0.9;

  bool get isExpense => group.type == FinanceGroupType.expenses;

  bool get hasLimit => scaledLimit > 0;

  bool get hasBudget => budgetLimit > 0;

  /// Over its real budget: the only case that raises an over-budget
  /// alarm. Income going over its target is good, so never for income.
  bool get isOverBudget => isExpense && hasBudget && budgetSpent > budgetLimit;

  /// A warning sign without an alarm: 90% of the real budget used, or
  /// this period's share of a longer budget used up.
  bool get needsWarning =>
      isExpense &&
      !isOverBudget &&
      ((hasBudget && budgetSpent >= budgetLimit * warningShare) ||
          (!isWholeBudget && hasLimit && spent > scaledLimit));

  double get diff => (budgetSpent - budgetLimit).abs();

  /// 0..1, clamped, for the progress bar. Neutral groups with no
  /// limit set are always shown as "full" but not flagged over.
  double get progress =>
      hasBudget ? (budgetSpent / budgetLimit).clamp(0, 1).toDouble() : 1.0;
}

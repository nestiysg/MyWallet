import 'package:get/get.dart';

import '../../../api/api_client.dart';
import '../../../api/finance_api.dart';
import '../../../shared/services/budget_alert_service.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../home/controllers/nav_controller.dart';
import '../../finance_items/models/finance_recurring_rule_model.dart';
import '../../finance_items/models/upcoming_occurrence.dart';
import '../models/finance_group_model.dart';
import '../models/finance_group_summary.dart';
import '../models/finance_period.dart';

export '../models/finance_period.dart';

class FinanceController extends GetxController {
  final _api = FinanceApi();

  final isLoading = false.obs;
  final period = FinancePeriod.monthly.obs;
  // Whole-periods offset from the current one (0 = current, -1 = last
  // week/month/year, +1 = next, ...). Ignored for FinancePeriod.all.
  final periodOffset = 0.obs;
  // Whether the next period has anything in it yet: a transaction
  // logged ahead of time or a recurring one due then. Past periods can
  // always step forward; the current and future ones only into this.
  final hasLaterData = false.obs;
  final groupSummaries = <FinanceGroupSummary>[].obs;
  final recurringRules = <FinanceRecurringRuleModel>[].obs;
  // groupId -> total of that group's real, future-dated financeItems
  // within upcomingCutoff (someone manually pre-logged a transaction
  // ahead of time — distinct from a recurring rule's projection, see
  // _fetchUpcomingRealTotals). Plain field, not Rx: always refreshed
  // in lockstep with groupSummaries within fetchFinanceData, so it's
  // already current by the time that Rx change triggers a rebuild.
  Map<String, double> _upcomingRealTotals = {};

  // Expenses over their real budget need attention (see
  // FinanceGroupSummary.isOverBudget); income exceeding its target
  // doesn't, and neither does a share of a longer budget, which only
  // shows a warning sign on its card.
  List<FinanceGroupSummary> get overLimitSummaries =>
      groupSummaries.where((s) => s.isOverBudget).toList();

  bool get canGoNext =>
      period.value != FinancePeriod.all &&
      (periodOffset.value < 0 || hasLaterData.value);

  // ── Dashboard summary (derived from groupSummaries — no extra
  // queries; recomputed automatically whenever groupSummaries changes,
  // e.g. on period switch or realtime writes) ──────────────────
  double get totalIncome => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.income)
      .fold(0.0, (total, s) => total + s.spent);

  double get totalExpense => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.expenses)
      .fold(0.0, (total, s) => total + s.spent);

  double get cashflow => totalIncome - totalExpense;

  double get savedPercent =>
      totalIncome > 0 ? (cashflow / totalIncome * 100) : 0;

  // Totals assume a single currency across a user's groups — the same
  // simplification already accepted for per-group badges elsewhere.
  String get summaryCurrency =>
      groupSummaries.isEmpty ? 'USD' : groupSummaries.first.group.currency;

  FinanceGroupSummary? get topExpenseSummary =>
      _topByType(FinanceGroupType.expenses);

  FinanceGroupSummary? get topIncomeSummary =>
      _topByType(FinanceGroupType.income);

  FinanceGroupSummary? _topByType(FinanceGroupType type) {
    final matches = groupSummaries
        .where((s) => s.group.type == type && s.spent > 0)
        .toList();
    if (matches.isEmpty) return null;
    matches.sort((a, b) => b.spent.compareTo(a.spent));
    return matches.first;
  }

  // Adds everything still ahead in the current, still-in-progress
  // period on top of real `spent`: not-yet-occurred recurring cycles
  // (from active financeRecurringRules, see _projectedRemainder) plus
  // real, future-dated financeItems someone already logged ahead of
  // time (see _upcomingRealTotals). A past period or the All view
  // always returns the real, unprojected spend.
  // Used by the Dashboard's Finances card, and by the Finance tab's
  // income group cards (expense cards compare `spent` against a
  // budget limit instead, where projecting forward wouldn't make
  // sense).
  double projectedSpent(FinanceGroupSummary s) =>
      s.spent +
      _projectedRemainder(s) +
      (_upcomingRealTotals[s.group.id] ?? 0);

  double get projectedTotalIncome => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.income)
      .fold(0.0, (total, s) => total + projectedSpent(s));

  double get projectedTotalExpense => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.expenses)
      .fold(0.0, (total, s) => total + projectedSpent(s));

  double get projectedCashflow => projectedTotalIncome - projectedTotalExpense;

  double get projectedSavedPercent => projectedTotalIncome > 0
      ? (projectedCashflow / projectedTotalIncome * 100)
      : 0;

  FinanceGroupSummary? get projectedTopExpenseSummary =>
      _projectedTopByType(FinanceGroupType.expenses);

  FinanceGroupSummary? get projectedTopIncomeSummary =>
      _projectedTopByType(FinanceGroupType.income);

  FinanceGroupSummary? _projectedTopByType(FinanceGroupType type) {
    final matches = groupSummaries
        .where((s) => s.group.type == type && projectedSpent(s) > 0)
        .toList();
    if (matches.isEmpty) return null;
    matches.sort(
      (a, b) => projectedSpent(b).compareTo(projectedSpent(a)),
    );
    return matches.first;
  }

  /// True when the current view is actually projecting anything ahead
  /// of real spend — a recurring rule's remainder, or a real future-
  /// dated item. Drives the Dashboard's "includes upcoming" caption.
  bool get hasActiveProjection => groupSummaries.any(
    (s) => _projectedRemainder(s) > 0 || (_upcomingRealTotals[s.group.id] ?? 0) > 0,
  );

  double _projectedRemainder(FinanceGroupSummary summary) {
    final window = projectionWindow;
    if (window == null) return 0;

    var remainder = 0.0;
    for (final rule in recurringRules) {
      if (rule.groupId != summary.group.id || !rule.active) continue;
      remainder += rule.amount * _occurrences(rule, window).length;
    }
    return remainder;
  }

  // The dates [rule] will still add a transaction on within [window].
  List<DateTime> _occurrences(
    FinanceRecurringRuleModel rule,
    (DateTime, DateTime) window,
  ) {
    final (from, to) = window;
    final dates = <DateTime>[];
    var next = _firstFutureOccurrence(rule.nextRunDate, rule.frequency);
    while (!next.isAfter(to)) {
      if (!next.isBefore(from)) dates.add(next);
      next = _advanceDate(next, rule.frequency);
    }
    return dates;
  }

  // A rule's nextRunDate can lag behind "now" if the daily recurring
  // generator on nestiy.com hasn't caught it up yet (it runs when the
  // account is opened and on the site's schedule). Fast-forward past any already-elapsed occurrences rather
  // than treating a rule that's fallen behind as "upcoming": those
  // dates are in the past, not ahead of us.
  DateTime _firstFutureOccurrence(
    DateTime nextRunDate,
    BudgetResetFrequency frequency,
  ) {
    final now = DateTime.now();
    var next = nextRunDate;
    while (!next.isAfter(now)) {
      next = _advanceDate(next, frequency);
    }
    return next;
  }

  // Where real, future-dated transactions stop being "upcoming" for
  // the current period: its actual last day, past range()'s "to-date"
  // cap. Null for a past or future period (its whole range is already
  // loaded) and for All (up to today).
  DateTime? get upcomingCutoff {
    if (period.value == FinancePeriod.all || periodOffset.value != 0) {
      return null;
    }
    return period.value.fullEnd();
  }

  // When recurring rules' coming transactions count for the viewed
  // period: the rest of the current period, or the whole of a future
  // one. Null for past periods and All, which have nothing ahead.
  (DateTime, DateTime)? get projectionWindow {
    final offset = periodOffset.value;
    if (period.value == FinancePeriod.all || offset < 0) return null;
    final end = period.value.fullEnd(offset: offset);
    if (offset == 0) return (DateTime.now(), end);
    final (start, _) = period.value.range(offset: offset);
    return (start, end);
  }

  // Every future occurrence of one group's active recurring rules
  // between now and upcomingCutoff — powers the Finance tab's group
  // page "Upcoming" section, across whichever period is selected.
  List<UpcomingOccurrence> upcomingOccurrencesForGroup(String groupId) {
    final window = projectionWindow;
    if (window == null) return [];

    final occurrences = <UpcomingOccurrence>[];
    for (final rule in recurringRules) {
      if (rule.groupId != groupId || !rule.active) continue;
      for (final date in _occurrences(rule, window)) {
        occurrences.add(
          UpcomingOccurrence(
            date: date,
            amount: rule.amount,
            currency: rule.currency,
            frequency: rule.frequency,
            note: rule.note,
          ),
        );
      }
    }

    occurrences.sort((a, b) => a.date.compareTo(b.date));
    return occurrences;
  }

  DateTime _advanceDate(DateTime base, BudgetResetFrequency frequency) {
    switch (frequency) {
      case BudgetResetFrequency.daily:
        return base.add(const Duration(days: 1));
      case BudgetResetFrequency.weekly:
        return base.add(const Duration(days: 7));
      case BudgetResetFrequency.monthly:
        return DateTime(base.year, base.month + 1, base.day);
      case BudgetResetFrequency.yearly:
        return DateTime(base.year + 1, base.month, base.day);
      case BudgetResetFrequency.none:
        // Not a repeat frequency: nothing comes after.
        return DateTime(9999);
    }
  }

  late final Worker _navWorker;
  late final Worker _dataChangeWorker;

  @override
  void onInit() {
    super.onInit();
    fetchFinanceData();

    // Refresh when the Budgets tab (index 1) is selected.
    final navController = Get.find<NavController>();
    _navWorker = ever(navController.currentIndex, (index) {
      if (index == 1) fetchFinanceData();
    });

    // Refresh when data changes (groups/items added, updated, deleted).
    final dataChangeService = Get.find<DataChangeService>();
    _dataChangeWorker = ever(dataChangeService.dataChanged, (_) {
      fetchFinanceData();
    });
  }

  @override
  void onClose() {
    _navWorker.dispose();
    _dataChangeWorker.dispose();
    super.onClose();
  }

  Future<void> selectPeriod(FinancePeriod value) async {
    if (value != period.value) {
      periodOffset.value = 0;
    }
    period.value = value;
    await fetchFinanceData();
  }

  void previousPeriod() {
    periodOffset.value -= 1;
    fetchFinanceData();
  }

  void nextPeriod() {
    if (!canGoNext) return;
    periodOffset.value += 1;
    fetchFinanceData();
  }

  Future<void> fetchFinanceData() async {
    try {
      isLoading.value = true;

      // nestiy.com returns the groups in the user's order (see reorderGroups).
      final groups = await _api.groups();

      if (groups.isEmpty) {
        groupSummaries.clear();
        recurringRules.clear();
        _upcomingRealTotals = {};
        return;
      }

      final offset = periodOffset.value;
      final (start, end) = period.value.range(offset: offset);
      // A group whose budget is longer than the viewed period (a yearly
      // budget viewed by month) or never resets is judged on its whole
      // budget cycle around this period, fetched separately below.
      final now = DateTime.now();
      final lastDay = end.isAfter(now) ? end : now;
      final budgetRanges = <String, (DateTime, DateTime)>{};
      final groupBudgetRange = <String, String>{};
      for (final group in groups) {
        if (group.type != FinanceGroupType.expenses ||
            group.limitAmount <= 0 ||
            group.budgetFitsIn(period.value)) {
          continue;
        }
        final (cycleStart, cycleEnd) = group.resetFrequency.cycleRange(start);
        final range = (cycleStart, cycleEnd.isAfter(lastDay) ? lastDay : cycleEnd);
        final key = '${range.$1.millisecondsSinceEpoch}-${range.$2.millisecondsSinceEpoch}';
        budgetRanges[key] = range;
        groupBudgetRange[group.id] = key;
      }
      // The next period, to tell whether there's anything to step forward into.
      final next = period.value != FinancePeriod.all && offset >= 0
          ? (
              period.value.range(offset: offset + 1).$1,
              period.value.fullEnd(offset: offset + 1),
            )
          : null;

      // Each group's spend in the range, real future-dated transactions
      // up to upcomingCutoff (someone pre-logging one ahead of time), and
      // the active recurring rules; then the longer budget cycles and the
      // next period, all at once.
      final budgetKeys = budgetRanges.keys.toList();
      final results = await Future.wait([
        _api.summary(start: start, end: end, upcomingUntil: upcomingCutoff),
        for (final key in budgetKeys)
          _api.summary(start: budgetRanges[key]!.$1, end: budgetRanges[key]!.$2),
        if (next != null) _api.summary(start: next.$1, end: next.$2),
      ]);
      final summary = results.first;
      final budgetSpent = {
        for (var i = 0; i < budgetKeys.length; i++) budgetKeys[i]: results[i + 1].spent,
      };

      recurringRules.assignAll(summary.rules);
      _upcomingRealTotals = summary.upcoming;
      hasLaterData.value =
          next != null &&
          (results.last.spent.values.any((v) => v != 0) ||
              summary.rules.any(
                (r) => r.active && _occurrences(r, next).isNotEmpty,
              ));

      groupSummaries.assignAll([
        for (final group in groups)
          if (groupBudgetRange[group.id] case final key?)
            FinanceGroupSummary(
              group: group,
              spent: summary.spent[group.id] ?? 0,
              scaledLimit: group.scaledLimitAmount(
                period: period.value,
                periodStart: start,
              ),
              budgetSpent: budgetSpent[key]?[group.id] ?? 0,
              budgetLimit: group.limitAmount,
            )
          else
            FinanceGroupSummary(
              group: group,
              spent: summary.spent[group.id] ?? 0,
              scaledLimit: group.scaledLimitAmount(
                period: period.value,
                periodStart: start,
              ),
            ),
      ]);
      // A new transaction may have pushed a group over its budget.
      Get.find<BudgetAlertService>().check();
    } catch (e) {
      customSnackBar(
        text: e is ApiException ? e.message : 'Failed to load finance data.',
        type: SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Moves a group card on the Finance tab (long-press and drag) and
  /// saves the new order. The list updates immediately; if the save
  /// fails it snaps back.
  Future<void> reorderGroups(int oldIndex, int newIndex) async {
    // ReorderableListView reports newIndex as if the item were still in
    // its old slot, so moving down overshoots by one.
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex == oldIndex) return;

    final previous = [...groupSummaries];
    final reordered = [...groupSummaries];
    reordered.insert(newIndex, reordered.removeAt(oldIndex));
    groupSummaries.assignAll(reordered);

    try {
      await _api.reorderGroups([for (final s in reordered) s.group.id]);
    } catch (_) {
      groupSummaries.assignAll(previous);
      customSnackBar(
        text: 'Failed to save group order. Please try again.',
        type: SnackBarType.error,
      );
    }
  }

  /// Stops the rule (Recurring Rules page) — same as the other two
  /// "stop recurring" paths elsewhere (the transaction delete dialog's
  /// "This & All Future" option, and turning the Recurring toggle off
  /// when editing a transaction). Every transaction it already
  /// generated — past or upcoming — is left untouched either way.
  Future<void> deactivateRecurringRule(FinanceRecurringRuleModel rule) async {
    try {
      await _api.stopRule(rule.id);
      recurringRules.removeWhere((r) => r.id == rule.id);
      customSnackBar(text: 'Recurring rule stopped.');
      Get.find<DataChangeService>().notifyDataChanged();
    } catch (_) {
      customSnackBar(
        text: 'Failed to stop recurring rule.',
        type: SnackBarType.error,
      );
    }
  }

  /// Updates amount/note/frequency on the rule template (Recurring
  /// Rules page "Edit"). Group/type/currency are intentionally not
  /// editable here — reassigning those is a bigger structural change
  /// than a quick edit; stop this rule and create a new one in the
  /// right group instead.
  ///
  /// If the frequency changed, nestiy.com counts the next date from
  /// today under the new interval; an amount/note-only edit keeps it.
  /// The server also fills in any repeats the rule still owes.
  Future<void> updateRecurringRule(
    FinanceRecurringRuleModel rule, {
    required double amount,
    required String? note,
    required BudgetResetFrequency frequency,
  }) async {
    try {
      final updated = await _api.updateRule(
        rule.id,
        amount: amount,
        note: note,
        frequency: frequency,
      );

      final index = recurringRules.indexWhere((r) => r.id == rule.id);
      if (index != -1) {
        final updatedRules = [...recurringRules];
        updatedRules[index] = updated;
        recurringRules.assignAll(updatedRules);
      }

      customSnackBar(text: 'Recurring rule updated.');
      Get.find<DataChangeService>().notifyDataChanged();
    } catch (_) {
      customSnackBar(
        text: 'Failed to update recurring rule.',
        type: SnackBarType.error,
      );
    }
  }

  /// Deletes the group and every transaction that belongs to it
  /// (plus its recurring rules and attached bill photos).
  Future<void> deleteGroup(FinanceGroupModel group) async {
    try {
      await _api.deleteGroup(group.id);
      groupSummaries.removeWhere((s) => s.group.id == group.id);

      customSnackBar(text: 'Group deleted successfully.');
      Get.find<DataChangeService>().notifyDataChanged();
    } catch (_) {
      customSnackBar(
        text: 'Failed to delete group. Please try again.',
        type: SnackBarType.error,
      );
    }
  }
}

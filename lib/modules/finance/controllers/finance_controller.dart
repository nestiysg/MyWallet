import 'package:get/get.dart';

import '../../../api/api_client.dart';
import '../../../api/finance_api.dart';
import '../../../api/shared_api.dart';
import '../../../shared/services/budget_alert_service.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/services/storage_service.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../home/controllers/nav_controller.dart';
import '../../finance_items/models/finance_recurring_rule_model.dart';
import '../../finance_items/models/upcoming_occurrence.dart';
import '../../finance_items/services/carry_forward_service.dart';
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
  // A shared group counts with this user's portion only.
  double get totalIncome => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.income)
      .fold(0.0, (total, s) => total + s.personalSpent);

  double get totalExpense => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.expenses)
      .fold(0.0, (total, s) => total + s.personalSpent);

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

  // What a group spent (or earned) in the viewed period plus what's
  // still to come in it (FinanceGroupSummary.upcoming: recurring
  // transactions due, ones added ahead). Past periods and All have
  // nothing to come.
  double projectedSpent(FinanceGroupSummary s) => s.spent + s.upcoming;

  // In your own totals a shared group is your portion (its upcoming
  // transactions are the whole group's, so they're left out).
  double _projectedPersonal(FinanceGroupSummary s) =>
      s.group.shared ? s.personalSpent : projectedSpent(s);

  double get projectedTotalIncome => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.income)
      .fold(0.0, (total, s) => total + _projectedPersonal(s));

  double get projectedTotalExpense => groupSummaries
      .where((s) => s.group.type == FinanceGroupType.expenses)
      .fold(0.0, (total, s) => total + _projectedPersonal(s));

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

  /// True when the current view counts anything still to come — a
  /// recurring rule's coming transactions, or a future-dated one.
  /// Drives the Dashboard's "includes upcoming" caption.
  bool get hasActiveProjection => groupSummaries.any((s) => s.upcoming > 0);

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
  (DateTime, DateTime)? get projectionWindow =>
      _windowFor(period.value, periodOffset.value);

  static (DateTime, DateTime)? _windowFor(FinancePeriod p, int offset) {
    if (p == FinancePeriod.all || offset < 0) return null;
    final end = p.fullEnd(offset: offset);
    if (offset == 0) return (DateTime.now(), end);
    final (start, _) = p.range(offset: offset);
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
    fetchFinanceData().then((_) => _prefetch());
    Get.find<BudgetAlertService>().check();

    // Refresh when the Expenses or Income tab is selected.
    final navController = Get.find<NavController>();
    _navWorker = ever(navController.currentIndex, (index) {
      if (index == NavController.expensesTab || index == NavController.incomeTab) {
        fetchFinanceData();
      }
    });

    // Reload everything when data changes (groups/items added, updated,
    // deleted); a new transaction may also push a group over its budget.
    final dataChangeService = Get.find<DataChangeService>();
    _dataChangeWorker = ever(dataChangeService.dataChanged, (_) {
      fetchFinanceData(reload: true).then((_) => _prefetch());
      Get.find<BudgetAlertService>().check();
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

  // What was loaded for each period viewed (key: period|offset), so
  // switching back to one shows it at once while it reloads quietly.
  // Cleared when anything changes.
  final _cache = <String, _PeriodData>{};
  // The groups, loaded once and again when anything changes; switching
  // periods doesn't need them again.
  List<FinanceGroupModel>? _groups;
  // Each group's first transaction date (null: none yet), looked up once
  // and again after a change. A group's budget counts from its first
  // transaction when that's before the group was made.
  final _firstDates = <String, DateTime?>{};
  /// The earliest transaction of any group (the start of All), once known.
  final firstTransactionDate = Rxn<DateTime>();

  String _keyOf(FinancePeriod p, int offset) =>
      '${p.name}|${p == FinancePeriod.all ? 0 : offset}';

  String get _currentKey => _keyOf(period.value, periodOffset.value);

  /// Shows the selected period: straight from the cache when it was
  /// loaded before, then fresh from nestiy.com. [reload] also reloads
  /// the groups and forgets the other periods (after a change).
  Future<void> fetchFinanceData({bool reload = false}) async {
    if (reload) {
      _cache.clear();
      _firstDates.clear();
    }
    final p = period.value;
    final offset = periodOffset.value;
    final key = _keyOf(p, offset);
    final cached = _cache[key];
    if (cached != null) _apply(cached);
    final showSpinner = cached == null;
    try {
      if (showSpinner) isLoading.value = true;
      if (reload || _groups == null) {
        _groups = await _api.groups();
        // Groups that carry forward automatically: add last cycle's balance first.
        await CarryForwardService.maybe?.runAuto(_groups!, notify: false);
      }
      final data = await _load(p, offset, _groups!);
      _cache[key] = data;
      if (_currentKey == key) _apply(data);
      _checkLater(p, offset, data);
    } catch (e) {
      if (cached == null) {
        customSnackBar(
          text: e is ApiException ? e.message : 'Failed to load finance data.',
          type: SnackBarType.error,
        );
      }
    } finally {
      if (showSpinner) isLoading.value = false;
    }
  }

  void _apply(_PeriodData data) {
    recurringRules.assignAll(data.rules);
    hasLaterData.value = data.hasLaterData;
    groupSummaries.assignAll(data.summaries);
  }

  // One period's totals: each group's spend in the range, real future-
  // dated transactions up to upcomingCutoff (someone pre-logging one
  // ahead of time) and the active recurring rules; plus all-time spend
  // for budgets that never reset. Both requests go at once.
  Future<_PeriodData> _load(
    FinancePeriod p,
    int offset,
    List<FinanceGroupModel> groups,
  ) async {
    final (start, end) = p.range(offset: offset);
    final cutoff = p == FinancePeriod.all || offset != 0 ? null : p.fullEnd();
    final needsAllTime = groups.any(
      (g) =>
          g.type == FinanceGroupType.expenses &&
          g.limitAmount > 0 &&
          g.resetFrequency == BudgetResetFrequency.none,
    );
    final now = DateTime.now();
    // A past period viewed by a group's own cycle: was its balance carried forward?
    final carriedOut = <String, double>{};
    final carry = CarryForwardService.maybe;
    final results = await Future.wait([
      _api.summary(start: start, end: end, upcomingUntil: cutoff),
      if (needsAllTime)
        _api.summary(start: kAllTimeStart, end: end.isAfter(now) ? end : now),
      _loadFirstDates(groups).then((_) => null),
      if (carry != null && offset < 0)
        Future.wait([
          for (final g in groups)
            if (CarryForwardService.matchesView(g, p))
              carry.carriedOut(g, start).then((v) {
                if (v != null) carriedOut[g.id] = v;
              }).catchError((_) {}),
        ]).then((_) => null),
    ]);
    final summary = results.first!;
    final allTime = needsAllTime ? results[1]!.spent : const <String, double>{};

    // What's still to come in the period, per group: recurring
    // transactions due, plus future-dated ones already added (the
    // current period only; a future period's range already holds those).
    final window = _windowFor(p, offset);
    double upcomingOf(String groupId) {
      var total = summary.upcoming[groupId] ?? 0;
      if (window == null) return total;
      for (final rule in summary.rules) {
        if (rule.groupId != groupId || !rule.active) continue;
        total += rule.amount * _occurrences(rule, window).length;
      }
      return total;
    }

    return _PeriodData(
      rules: summary.rules,
      summaries: [
        for (final group in groups)
          FinanceGroupSummary(
            group: group,
            spent: summary.spent[group.id] ?? 0,
            scaledLimit: group.scaledLimitAmount(
                  period: p,
                  periodStart: start,
                  firstTransaction: _firstDates[group.id],
                ),
            upcoming: upcomingOf(group.id),
            myShare: group.shared ? summary.myShare[group.id] ?? 0 : null,
            carriedOut: carriedOut[group.id],
            carriedTo: carriedOut.containsKey(group.id) ? CarryForwardService.nextName(group, start, short: true) : null,
            isVirtual:
                group.resetFrequency != BudgetResetFrequency.none &&
                !group.budgetFitsIn(p),
            allTimeSpent:
                group.type == FinanceGroupType.expenses &&
                    group.limitAmount > 0 &&
                    group.resetFrequency == BudgetResetFrequency.none
                ? allTime[group.id] ?? 0
                : null,
          ),
      ],
    );
  }

  /// The earliest first transaction of any group, if known.
  DateTime? get firstTransaction {
    DateTime? first;
    for (final d in _firstDates.values) {
      if (d != null && (first == null || d.isBefore(first))) first = d;
    }
    return first;
  }

  // Looks up the first transaction of each group not looked up yet: the
  // count of its transactions, then the oldest one (they come newest
  // first). Three groups at a time, so the app's first open doesn't send
  // the website a burst of requests.
  Future<void> _loadFirstDates(List<FinanceGroupModel> groups) async {
    final missing = groups.where((g) => !_firstDates.containsKey(g.id)).toList();
    if (missing.isEmpty) {
      firstTransactionDate.value = firstTransaction;
      return;
    }
    final now = DateTime.now();
    final queue = missing.iterator;
    await Future.wait([
      for (var worker = 0; worker < 3; worker++)
        () async {
          while (queue.moveNext()) {
            await _loadFirstDate(queue.current, now);
          }
        }(),
    ]);
    firstTransactionDate.value = firstTransaction;
  }

  Future<void> _loadFirstDate(FinanceGroupModel g, DateTime now) async {
    try {
      final page = await _api.items(groupId: g.id, start: kAllTimeStart, end: now, limit: 1);
      if (page.count == 0) {
        _firstDates[g.id] = null;
        return;
      }
      final oldest = page.count == 1
          ? page
          : await _api.items(
              groupId: g.id,
              start: kAllTimeStart,
              end: now,
              offset: page.count - 1,
              limit: 1,
            );
      if (oldest.items.isNotEmpty) _firstDates[g.id] = oldest.items.first.date;
    } catch (_) {
      // Counted from the group's creation this time; tried again later.
    }
  }

  // Whether the period after [offset] has anything in it yet, so the
  // forward arrow can step into it. Checked after the period shows, so
  // it never holds the screen up.
  Future<void> _checkLater(FinancePeriod p, int offset, _PeriodData data) async {
    if (p == FinancePeriod.all || offset < 0) return;
    final next = (p.range(offset: offset + 1).$1, p.fullEnd(offset: offset + 1));
    var later = data.rules.any((r) => r.active && _occurrences(r, next).isNotEmpty);
    if (!later) {
      try {
        final s = await _api.summary(start: next.$1, end: next.$2);
        later = s.spent.values.any((v) => v != 0);
      } catch (_) {
        return;
      }
    }
    data.hasLaterData = later;
    if (_currentKey == _keyOf(p, offset)) hasLaterData.value = later;
  }

  // Loads the other periods' current totals (and last period's) in the
  // background, so the first switch to them is instant too.
  Future<void> _prefetch() async {
    final groups = _groups;
    if (groups == null) return;
    final wanted = <(FinancePeriod, int)>[
      for (final p in FinancePeriod.values) (p, 0),
      if (period.value != FinancePeriod.all) (period.value, -1),
    ];
    await Future.wait([
      for (final (p, offset) in wanted)
        if (!_cache.containsKey(_keyOf(p, offset)))
          _load(p, offset, groups).then((data) {
            _cache[_keyOf(p, offset)] = data;
            _checkLater(p, offset, data);
          }).catchError((_) {}),
    ]);
  }

  /// The Expenses or Income tab's groups, in the user's order; closed ones
  /// only when [showClosed] is on.
  List<FinanceGroupSummary> summariesOf(FinanceGroupType type) => groupSummaries
      .where((s) => s.group.type == type && (showClosed.value || !s.group.closed))
      .toList();

  /// How many of this tab's groups are closed.
  int closedCountOf(FinanceGroupType type) =>
      groupSummaries.where((s) => s.group.type == type && s.group.closed).length;

  /// Closed groups shown (grey) on the Expenses and Income tabs; remembered.
  late final showClosed = (Get.isRegistered<StorageService>()
          ? Get.find<StorageService>().getBool(_showClosedKey) ?? false
          : false)
      .obs;
  static const _showClosedKey = 'finance_show_closed_groups';

  /// Settings from another phone arrived (CloudSettingsService).
  void reloadSettings() {
    if (Get.isRegistered<StorageService>()) showClosed.value = Get.find<StorageService>().getBool(_showClosedKey) ?? false;
  }

  void toggleShowClosed() {
    showClosed.value = !showClosed.value;
    if (Get.isRegistered<StorageService>()) Get.find<StorageService>().setBool(_showClosedKey, showClosed.value);
  }

  /// Closes a group (grey, hidden unless "Show closed" is on) or opens it again.
  Future<void> setGroupClosed(FinanceGroupModel group, bool closed) async {
    try {
      final updated = await _api.closeGroup(group.id, closed);
      _replaceGroup(updated);
      customSnackBar(text: closed ? '"${group.name}" is closed.' : '"${group.name}" is open again.');
    } catch (e) {
      customSnackBar(
        text: e is ApiException ? e.message : 'Couldn\'t change the group. Please try again.',
        type: SnackBarType.error,
      );
    }
  }

  /// Puts a changed group (closed, members, email) into the lists without reloading.
  void updateGroup(FinanceGroupModel updated) => _replaceGroup(updated);

  void _replaceGroup(FinanceGroupModel updated) {
    FinanceGroupSummary swap(FinanceGroupSummary s) => s.group.id != updated.id
        ? s
        : FinanceGroupSummary(
            group: updated,
            spent: s.spent,
            scaledLimit: s.scaledLimit,
            isVirtual: s.isVirtual,
            upcoming: s.upcoming,
            myShare: s.myShare,
            allTimeSpent: s.isAllTime ? s.budgetSpent : null,
          );
    groupSummaries.assignAll(groupSummaries.map(swap).toList());
    for (final data in _cache.values) {
      data.summaries.setAll(0, data.summaries.map(swap).toList());
    }
    _groups = _groups?.map((g) => g.id == updated.id ? updated : g).toList();
  }

  /// Reorders within the cards the tab shows ([visible]), which may hide
  /// closed groups, by moving the card among all of the user's groups.
  Future<void> reorderVisible(List<FinanceGroupSummary> visible, int oldIndex, int newIndex) {
    if (oldIndex >= visible.length) return Future.value();
    if (newIndex > oldIndex) newIndex -= 1;
    newIndex = newIndex.clamp(0, visible.length - 1);
    final from = groupSummaries.indexWhere((s) => s.group.id == visible[oldIndex].group.id);
    final to = groupSummaries.indexWhere((s) => s.group.id == visible[newIndex].group.id);
    if (from < 0 || to < 0) return Future.value();
    return reorderGroups(from, to > from ? to + 1 : to);
  }

  /// Moves a group card on the Expenses or Income tab, where the indexes
  /// count only that tab's groups. The other tab's groups keep their places.
  Future<void> reorderGroupsOfType(
    FinanceGroupType type,
    int oldIndex,
    int newIndex,
  ) {
    final ofType = [
      for (var i = 0; i < groupSummaries.length; i++)
        if (groupSummaries[i].group.type == type) i,
    ];
    if (oldIndex >= ofType.length) return Future.value();
    // ReorderableListView reports newIndex as if the item were still in
    // its old slot, so moving down overshoots by one.
    if (newIndex > oldIndex) newIndex -= 1;
    newIndex = newIndex.clamp(0, ofType.length - 1);
    final from = ofType[oldIndex];
    final to = ofType[newIndex];
    return reorderGroups(from, to > from ? to + 1 : to);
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
      // Other periods were loaded in the old order.
      _groups = [for (final s in reordered) s.group];
      _cache.removeWhere((key, _) => key != _currentKey);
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
        amount: amount.abs(),
        note: note,
        frequency: frequency,
        reversed: rule.amount < 0,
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

  /// Leaves someone else's shared group (only once settled up). True when left.
  Future<bool> leaveGroup(FinanceGroupModel group) async {
    try {
      await SharedApi().leave(group.id);
      groupSummaries.removeWhere((s) => s.group.id == group.id);
      customSnackBar(text: 'You left "${group.name}".');
      Get.find<DataChangeService>().notifyDataChanged();
      return true;
    } on ApiException catch (e) {
      customSnackBar(text: e.message, type: SnackBarType.error);
      return false;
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

/// One period's loaded totals (see FinanceController._load).
class _PeriodData {
  _PeriodData({required this.rules, required this.summaries});

  final List<FinanceRecurringRuleModel> rules;
  final List<FinanceGroupSummary> summaries;
  bool hasLaterData = false;
}

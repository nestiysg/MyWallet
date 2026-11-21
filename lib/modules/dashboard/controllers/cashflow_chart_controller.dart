import 'package:get/get.dart';

import '../../../api/api_client.dart';
import '../../../api/finance_api.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/services/cloud_settings_service.dart';
import '../../../shared/services/storage_service.dart';
import '../../finance/controllers/finance_controller.dart';
import '../../finance/models/finance_group_model.dart';

/// One bar slot of the cashflow graph: a day, month or year.
class CashflowBucket {
  CashflowBucket(this.start, this.end);

  final DateTime start;
  final DateTime end;
  double income = 0;
  double expenses = 0;

  /// Still to come: recurring transactions due, or ones added ahead.
  bool get isUpcoming => start.isAfter(DateTime.now());
}

enum CashflowUnit { day, month, year }

/// Data for the home page's income / expenses / cashflow graph, for the
/// period selected on [FinanceController]: each day (week, month view),
/// month (year view) or month or year (All) with its income and expenses,
/// including what's still to come this period.
class CashflowChartController extends GetxController {
  static const _hiddenKey = 'finance_amounts_hidden';

  final _api = FinanceApi();

  final buckets = <CashflowBucket>[].obs;
  final unit = CashflowUnit.day.obs;
  final isLoading = false.obs;

  /// Amounts shown as dots (the eye button), remembered on this phone.
  final hidden = false.obs;

  // Daily totals per period viewed (key: period|offset), so switching
  // back is instant. Cleared when anything changes.
  final _cache = <String, Map<DateTime, (double, double)>>{};
  // False once nestiy.com answered it doesn't know the "daily" action
  // (before website v76); then each bar is a summary request instead.
  bool _hasDaily = true;
  int _request = 0;
  // The period the graph is drawn for.
  String? _shownKey;

  final _workers = <Worker>[];

  FinanceController get _finance => Get.find<FinanceController>();
  StorageService get _storage => Get.find<StorageService>();

  @override
  void onInit() {
    super.onInit();
    hidden.value = _storage.getBool(_hiddenKey) ?? false;
    // Settings from another phone (CloudSettingsService).
    if (Get.isRegistered<CloudSettingsService>()) {
      _workers.add(ever(Get.find<CloudSettingsService>().applied, (_) => hidden.value = _storage.getBool(_hiddenKey) ?? false));
    }
    // FinanceController updates its groups once a period has loaded
    // (from its cache at once, then fresh), which is when to redraw.
    _workers.add(ever(_finance.groupSummaries, (_) => refreshChart()));
    _workers.add(ever(_finance.period, (_) => refreshChart()));
    _workers.add(ever(_finance.periodOffset, (_) => refreshChart()));
    _workers.add(ever(Get.find<DataChangeService>().dataChanged, (_) => _cache.clear()));
    refreshChart();
  }

  @override
  void onClose() {
    for (final w in _workers) {
      w.dispose();
    }
    super.onClose();
  }

  void toggleHidden() {
    hidden.value = !hidden.value;
    _storage.setBool(_hiddenKey, hidden.value);
  }

  /// [attempt]: a failed load is tried again a few times (the app's first
  /// open sends many requests at once, and the website may turn some away).
  Future<void> refreshChart({int attempt = 0}) async {
    final p = _finance.period.value;
    final offset = p == FinancePeriod.all ? 0 : _finance.periodOffset.value;
    final key = '${p.name}|$offset';
    final request = ++_request;
    var start = p.range(offset: offset).$1;
    final end = p.fullEnd(offset: offset);
    if (p == FinancePeriod.all) {
      // All "starts" in 1970, but nestiy.com answers at most 40 years of days:
      // ask from the first transaction (or 30 years back if not known yet).
      final earliest = DateTime(end.year - 30, end.month, end.day);
      final first = _finance.firstTransaction ?? _earliestGroup();
      start = first != null && first.isAfter(earliest) ? DateTime(first.year, first.month, first.day) : earliest;
    }

    final cached = _cache[key];
    if (cached != null) {
      _build(p, start, end, cached);
      _shownKey = key;
      return;
    }
    if (buckets.isEmpty || _shownKey != key) isLoading.value = true;
    try {
      final days = await _loadDays(p, start, end);
      _cache[key] = days;
      if (request == _request) {
        _build(p, start, end, days);
        _shownKey = key;
      }
    } catch (_) {
      // Keep what's shown if it's this period; never another period's graph.
      if (request == _request && _shownKey != key) buckets.clear();
      if (request == _request && attempt < 3) {
        Future.delayed(Duration(seconds: 1 << attempt), () {
          if (request == _request && !isClosed) refreshChart(attempt: attempt + 1);
        });
      }
    } finally {
      if (request == _request) isLoading.value = false;
    }
  }

  Future<Map<DateTime, (double, double)>> _loadDays(
    FinancePeriod p,
    DateTime start,
    DateTime end,
  ) async {
    if (_hasDaily) {
      try {
        return await _api.daily(start: start, end: end);
      } on ApiException catch (e) {
        if (e.status != 404) rethrow;
        _hasDaily = false;
      }
    }
    // Older website: one summary request per bar, filed under each
    // bar's first day.
    final types = {
      for (final s in _finance.groupSummaries) s.group.id: s.group.type,
    };
    final first = p == FinancePeriod.all
        ? _finance.firstTransaction ?? _earliestGroup() ?? start
        : start;
    final (_, ranges) = _bucketRanges(p, first, end);
    final results = await Future.wait([
      for (final (from, to) in ranges) _api.summary(start: from, end: to),
    ]);
    final days = <DateTime, (double, double)>{};
    for (var i = 0; i < ranges.length; i++) {
      var income = 0.0, expenses = 0.0;
      results[i].spent.forEach((groupId, amount) {
        if (types[groupId] == FinanceGroupType.income) {
          income += amount;
        } else {
          expenses += amount;
        }
      });
      if (income != 0 || expenses != 0) days[ranges[i].$1] = (income, expenses);
    }
    return days;
  }

  DateTime? _earliestGroup() {
    DateTime? first;
    for (final s in _finance.groupSummaries) {
      final c = s.group.createdAt;
      if (c.year > 1970 && (first == null || c.isBefore(first))) first = c;
    }
    return first;
  }

  void _build(
    FinancePeriod p,
    DateTime start,
    DateTime end,
    Map<DateTime, (double, double)> days,
  ) {
    // All starts at the first day with a transaction.
    var first = start;
    if (p == FinancePeriod.all) {
      final dates = days.keys.toList()..sort();
      first = dates.isEmpty ? DateTime(end.year, end.month, end.day) : dates.first;
    }
    final (u, ranges) = _bucketRanges(p, first, end);
    final result = [for (final (from, to) in ranges) CashflowBucket(from, to)];

    CashflowBucket? bucketOf(DateTime date) {
      for (final b in result) {
        if (!date.isBefore(b.start) && !date.isAfter(b.end)) return b;
      }
      return null;
    }

    days.forEach((day, totals) {
      final b = bucketOf(day);
      if (b == null) return;
      b.income += totals.$1;
      b.expenses += totals.$2;
    });
    // Recurring transactions still to come this period (not yet added,
    // so not in the daily totals).
    for (final s in _finance.groupSummaries) {
      for (final o in _finance.upcomingOccurrencesForGroup(s.group.id)) {
        final b = bucketOf(o.date);
        if (b == null) continue;
        if (s.group.type == FinanceGroupType.income) {
          b.income += o.amount;
        } else {
          b.expenses += o.amount;
        }
      }
    }
    unit.value = u;
    buckets.assignAll(result);
  }

  // The bars for a period: days for a week or month, months for a year,
  // and for All, days, months or years depending on how far back it goes.
  static (CashflowUnit, List<(DateTime, DateTime)>) _bucketRanges(
    FinancePeriod p,
    DateTime first,
    DateTime end,
  ) {
    DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);
    final firstDay = DateTime(first.year, first.month, first.day);
    var u = switch (p) {
      FinancePeriod.weekly || FinancePeriod.monthly => CashflowUnit.day,
      FinancePeriod.yearly => CashflowUnit.month,
      FinancePeriod.all => CashflowUnit.day,
    };
    if (p == FinancePeriod.all) {
      final months = (end.year - firstDay.year) * 12 + end.month - firstDay.month;
      u = end.difference(firstDay).inDays <= 31
          ? CashflowUnit.day
          : months < 36
          ? CashflowUnit.month
          : CashflowUnit.year;
    }
    final ranges = <(DateTime, DateTime)>[];
    switch (u) {
      case CashflowUnit.day:
        for (var d = firstDay; !d.isAfter(end); d = DateTime(d.year, d.month, d.day + 1)) {
          ranges.add((d, endOfDay(d)));
        }
      case CashflowUnit.month:
        for (var m = DateTime(firstDay.year, firstDay.month); !m.isAfter(end); m = DateTime(m.year, m.month + 1)) {
          ranges.add((m, endOfDay(DateTime(m.year, m.month + 1, 0))));
        }
      case CashflowUnit.year:
        for (var y = firstDay.year; y <= end.year; y++) {
          ranges.add((DateTime(y), endOfDay(DateTime(y, 12, 31))));
        }
    }
    return (u, ranges);
  }
}

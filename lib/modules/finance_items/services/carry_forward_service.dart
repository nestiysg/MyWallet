import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../api/finance_api.dart';
import '../../../shared/services/cloud_settings_service.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/services/storage_service.dart';
import '../../finance/models/finance_group_model.dart';
import '../../finance/models/finance_period.dart';
import '../models/finance_item_model.dart';

/// Last cycle's balance of a budget group, and whether it was carried into this one.
class CarryForwardState {
  const CarryForwardState({
    required this.frequency,
    required this.previousStart,
    required this.currentStart,
    required this.balance,
    this.carried,
    this.carriedItemId,
  });

  final BudgetResetFrequency frequency;
  final DateTime previousStart;
  final DateTime currentStart;

  /// Left over (+) or over budget (−) last cycle.
  final double balance;

  /// What was carried into this cycle (+ left over, − overspend), once done.
  final double? carried;

  /// The carry-forward transaction in this cycle (Undo deletes it).
  final String? carriedItemId;

  bool get isCarried => carried != null;
}

/// Carry forward (owner, Dec 2026): a budget group that resets (weekly,
/// monthly, yearly) can bring last cycle's balance into this cycle as a
/// transaction: what was left over as "+ Cash in", an overspend as a spend,
/// with the note "Carried forward from November". By hand it's dated the day
/// the user adds it; automatically (every cycle) the day the budget resets.
/// The budget itself never changes.
///
/// Whether it was carried is found from that transaction (so every phone
/// agrees); the automatic switch is kept with the account
/// (CloudSettingsService).
class CarryForwardService extends GetxService {
  /// Groups that carry forward automatically.
  static const autoKey = 'finance_carry_forward_auto';

  /// The carry-forward transaction's note starts with this (finance.php searches notes by prefix).
  static const notePrefix = 'Carried forward';

  static CarryForwardService? get maybe =>
      Get.isRegistered<CarryForwardService>() ? Get.find<CarryForwardService>() : null;

  FinanceApi api = FinanceApi();
  final auto = <String>{}.obs;

  // Auto groups already checked this cycle while the app runs ("groupId|cycle start").
  final _checked = <String>{};

  StorageService get _storage => Get.find<StorageService>();

  CarryForwardService init() {
    _read();
    if (Get.isRegistered<CloudSettingsService>()) {
      // Settings from another phone.
      ever(Get.find<CloudSettingsService>().applied, (_) => _read());
    }
    return this;
  }

  void _read() => auto.assignAll(_storage.getStringList(autoKey) ?? const []);

  void _notify() {
    if (Get.isRegistered<DataChangeService>()) Get.find<DataChangeService>().notifyDataChanged();
  }

  /// Only an expense budget that resets, in the user's own (not shared, not closed) group.
  static bool appliesTo(FinanceGroupModel g) =>
      g.type == FinanceGroupType.expenses &&
      g.resetFrequency != BudgetResetFrequency.none &&
      g.resetFrequency != BudgetResetFrequency.daily &&
      g.limitAmount > 0 &&
      !g.shared &&
      !g.closed;

  static String _key(String groupId, DateTime cycleStart) =>
      '$groupId|${DateFormat('yyyy-MM-dd').format(cycleStart)}';

  /// This cycle's and last cycle's first days.
  static (DateTime, DateTime) cycles(BudgetResetFrequency f, [DateTime? now]) {
    final current = f.cycleRange(now ?? DateTime.now()).$1;
    final previous = f.cycleRange(current.subtract(const Duration(hours: 12))).$1;
    return (previous, current);
  }

  /// The carry-forward transaction already in the cycle starting [start], if any.
  Future<FinanceItemModel?> _carryItem(FinanceGroupModel g, DateTime start) async {
    final end = g.resetFrequency.cycleRange(start).$2;
    final page = await api.items(groupId: g.id, start: start, end: end, q: notePrefix, limit: 10);
    for (final item in page.items) {
      if ((item.note ?? '').toLowerCase().startsWith(notePrefix.toLowerCase())) return item;
    }
    return null;
  }

  /// Last cycle's balance (its carry-forward transaction included, so it
  /// chains) and whether it was carried. Null when the group can't carry
  /// forward or didn't exist yet last cycle.
  Future<CarryForwardState?> state(FinanceGroupModel g, {DateTime? now}) async {
    if (!appliesTo(g)) return null;
    final (previous, current) = cycles(g.resetFrequency, now);
    final previousEnd = g.resetFrequency.cycleRange(previous).$2;
    final results = await Future.wait([
      api.items(groupId: g.id, start: previous, end: previousEnd, limit: 1),
      _carryItem(g, current),
    ]);
    final page = results[0] as FinanceItemsPage;
    final item = results[1] as FinanceItemModel?;
    if (page.count == 0 && g.createdAt.year > 1970 && g.createdAt.isAfter(previousEnd)) return null;
    final balance = g.limitAmount - page.total;
    return CarryForwardState(
      frequency: g.resetFrequency,
      previousStart: previous,
      currentStart: current,
      balance: (balance * 100).roundToDouble() / 100,
      // An expense group's cash-in is stored negative: a carried leftover is −amount.
      carried: item == null ? null : -item.amount,
      carriedItemId: item?.id,
    );
  }

  /// Adds the carry-forward transaction: a leftover as "+ Cash in", an
  /// overspend as a spend. Dated [date] (today when added by hand).
  Future<void> add(FinanceGroupModel g, CarryForwardState s, {DateTime? date, bool notify = true}) async {
    if (s.balance == 0) return;
    await api.saveItem(
      groupId: g.id,
      amount: s.balance.abs(),
      note: '$notePrefix from ${s.lastName}',
      date: date ?? DateTime.now(),
      isRecurring: false,
      reversed: s.balance > 0,
    );
    if (notify) _notify();
  }

  /// Deletes the carry-forward transaction.
  Future<void> undo(CarryForwardState s) async {
    final id = s.carriedItemId;
    if (id == null) return;
    await api.deleteItem(id);
    _checked.removeWhere((k) => k.endsWith('|${DateFormat('yyyy-MM-dd').format(s.currentStart)}'));
    _notify();
  }

  /// A view of the group by its own cycle (a monthly budget under Monthly).
  static bool matchesView(FinanceGroupModel g, FinancePeriod p) => switch (g.resetFrequency) {
    BudgetResetFrequency.weekly => p == FinancePeriod.weekly,
    BudgetResetFrequency.monthly => p == FinancePeriod.monthly,
    BudgetResetFrequency.yearly => p == FinancePeriod.yearly,
    _ => false,
  };

  /// The cycle after the one starting [cycleStart].
  static DateTime nextCycle(FinanceGroupModel g, DateTime cycleStart) =>
      g.resetFrequency.cycleRange(g.resetFrequency.cycleRange(cycleStart).$2.add(const Duration(hours: 12))).$1;

  /// "December" (monthly), "the week of 7 Dec", "2027": the cycle after [cycleStart].
  static String nextName(FinanceGroupModel g, DateTime cycleStart, {bool short = false}) {
    final next = nextCycle(g, cycleStart);
    return switch (g.resetFrequency) {
      BudgetResetFrequency.weekly => short ? 'next week' : 'the week of ${DateFormat('d MMM').format(next)}',
      BudgetResetFrequency.yearly => '${next.year}',
      _ => DateFormat(short ? 'MMM' : 'MMMM').format(next),
    };
  }

  /// What was carried out of the cycle starting [cycleStart] into the next
  /// one (+ left over, − overspend), or null when it wasn't (or that next
  /// cycle hasn't begun).
  Future<double?> carriedOut(FinanceGroupModel g, DateTime cycleStart) async {
    if (!appliesTo(g)) return null;
    final next = nextCycle(g, cycleStart);
    if (next.isAfter(DateTime.now())) return null;
    final item = await _carryItem(g, next);
    return item == null ? null : -item.amount;
  }

  bool isAuto(String groupId) => auto.contains(groupId);

  /// Carry forward automatically every cycle (also carries this cycle's now).
  Future<void> setAuto(FinanceGroupModel g, bool on) async {
    if (on) {
      auto.add(g.id);
    } else {
      auto.remove(g.id);
    }
    await _storage.setStringList(autoKey, auto.toList());
    if (on) await runAuto([g]);
  }

  /// For every group set to carry forward automatically, adds last cycle's
  /// balance once per cycle, dated the day the budget reset.
  /// [notify]: tell the screens to reload.
  /// True when it added any.
  Future<bool> runAuto(List<FinanceGroupModel> groups, {bool notify = true}) async {
    var changed = false;
    for (final g in groups) {
      if (!auto.contains(g.id) || !appliesTo(g)) continue;
      final (_, current) = cycles(g.resetFrequency);
      final key = _key(g.id, current);
      if (_checked.contains(key)) continue;
      try {
        final s = await state(g);
        _checked.add(key);
        if (s == null || s.isCarried || s.balance == 0) continue;
        // The day the budget reset (midday, so no time zone moves it to the day before).
        await add(g, s, date: current.add(const Duration(hours: 12)), notify: false);
        changed = true;
      } catch (_) {
        _checked.remove(key);
        // Offline or the account's limit: the next check tries again.
      }
    }
    if (changed && notify) _notify();
    return changed;
  }

  /// [runAuto] for all the user's groups (when the app starts).
  Future<void> runAutoAll() async {
    if (auto.isEmpty) return;
    try {
      await runAuto(await api.groups());
    } catch (_) {}
  }
}

/// Names of the cycles for the card: "November", "December" for a monthly
/// budget; "Week of 24 Nov", "this week"; "2025", "2026".
extension CarryForwardWords on CarryForwardState {
  String _name(DateTime start, {required bool current}) {
    switch (frequency) {
      case BudgetResetFrequency.weekly:
        return current ? 'this week' : 'Week of ${DateFormat('d MMM').format(start)}';
      case BudgetResetFrequency.yearly:
        return '${start.year}';
      case BudgetResetFrequency.daily:
        return current ? 'today' : DateFormat('d MMM').format(start);
      default:
        // The year too when last month was in another year (December 2025 → January).
        return previousStart.year != currentStart.year
            ? DateFormat('MMMM y').format(start)
            : DateFormat('MMMM').format(start);
    }
  }

  /// Last cycle: "November".
  String get lastName => _name(previousStart, current: false);

  /// This cycle: "December".
  String get thisName => _name(currentStart, current: true);

  /// This cycle, short, for the button: "Dec", "Jan 2027" across years, "this week", "2026".
  String get thisShort => frequency == BudgetResetFrequency.monthly
      ? (previousStart.year != currentStart.year
            ? DateFormat('MMM y').format(currentStart)
            : DateFormat('MMM').format(currentStart))
      : thisName;

  /// "every month".
  String get everyCycle => switch (frequency) {
    BudgetResetFrequency.daily => 'every day',
    BudgetResetFrequency.weekly => 'every week',
    BudgetResetFrequency.yearly => 'every year',
    _ => 'every month',
  };
}

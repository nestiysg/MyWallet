import 'dart:convert';
import 'dart:math' as math;

import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../api/finance_api.dart';
import '../../../shared/services/cloud_settings_service.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/services/storage_service.dart';
import '../../finance/models/finance_group_model.dart';

/// Last cycle's balance of a budget group, and whether it was carried into this one.
class CarryForwardState {
  const CarryForwardState({
    required this.frequency,
    required this.previousStart,
    required this.currentStart,
    required this.balance,
    this.carried,
  });

  final BudgetResetFrequency frequency;
  final DateTime previousStart;
  final DateTime currentStart;

  /// Left over (+) or over budget (−) last cycle, counting what was carried into it.
  final double balance;

  /// What was carried into this cycle, once done.
  final double? carried;

  bool get isCarried => carried != null;
}

/// Carry forward (owner, Dec 2026): a budget group that resets (daily,
/// weekly, monthly, yearly) can add last cycle's balance to this cycle's
/// budget: what was left over raises it, an overspend lowers it. By hand
/// (the card at the top of the group) or automatically every cycle.
///
/// It changes the budget, not the money: no transaction is added, so
/// expenses, income and cashflow stay true. The amounts and the
/// automatic switch are kept with the account (CloudSettingsService), so
/// every phone shows the same budgets.
class CarryForwardService extends GetxService {
  /// {"groupId|yyyy-MM-dd" (the cycle's first day): amount carried into it}.
  static const amountsKey = 'finance_carry_forward';

  /// Groups that carry forward automatically.
  static const autoKey = 'finance_carry_forward_auto';

  static CarryForwardService? get maybe =>
      Get.isRegistered<CarryForwardService>() ? Get.find<CarryForwardService>() : null;

  FinanceApi api = FinanceApi();
  final carried = <String, double>{}.obs;
  final auto = <String>{}.obs;

  StorageService get _storage => Get.find<StorageService>();

  CarryForwardService init() {
    _read();
    if (Get.isRegistered<CloudSettingsService>()) {
      // Settings from another phone: show its carries too.
      ever(Get.find<CloudSettingsService>().applied, (_) => _read());
    }
    return this;
  }

  void _read() {
    final map = <String, double>{};
    final raw = _storage.getString(amountsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        (jsonDecode(raw) as Map).forEach((k, v) {
          if (v is num) map['$k'] = v.toDouble();
        });
      } catch (_) {}
    }
    carried.assignAll(map);
    auto.assignAll(_storage.getStringList(autoKey) ?? const []);
  }

  Future<void> _save({bool notify = true}) async {
    await _storage.setString(amountsKey, jsonEncode(Map<String, double>.of(carried)));
    if (notify && Get.isRegistered<DataChangeService>()) Get.find<DataChangeService>().notifyDataChanged();
  }

  /// Only an expense budget that resets, in the user's own (not shared, not closed) group.
  static bool appliesTo(FinanceGroupModel g) =>
      g.type == FinanceGroupType.expenses &&
      g.resetFrequency != BudgetResetFrequency.none &&
      g.limitAmount > 0 &&
      !g.shared &&
      !g.closed;

  static String _key(String groupId, DateTime cycleStart) =>
      '$groupId|${DateFormat('yyyy-MM-dd').format(cycleStart)}';

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// What was carried into the group's cycle starting [cycleStart] (0 if nothing).
  double carriedInto(String groupId, DateTime cycleStart) => carried[_key(groupId, cycleStart)] ?? 0;

  /// Extra budget for a view of the group starting at [periodStart]: what
  /// was carried into the cycle that begins there. Carries between cycles
  /// inside a longer view (months of a year) cancel out, so only the one
  /// coming in from before the view counts. 0 for a view shorter than the
  /// group's cycle (the caller skips those).
  double extraFor(FinanceGroupModel g, DateTime periodStart) {
    if (!appliesTo(g)) return 0;
    final start = g.resetFrequency.cycleRange(periodStart).$1;
    if (!_sameDay(start, periodStart)) return 0;
    return carriedInto(g.id, start);
  }

  /// This cycle's and last cycle's first days.
  static (DateTime, DateTime) cycles(BudgetResetFrequency f, [DateTime? now]) {
    final current = f.cycleRange(now ?? DateTime.now()).$1;
    final previous = f.cycleRange(current.subtract(const Duration(hours: 12))).$1;
    return (previous, current);
  }

  /// Last cycle's balance and whether it was carried. Null when the group
  /// can't carry forward or didn't exist yet last cycle.
  Future<CarryForwardState?> state(FinanceGroupModel g, {DateTime? now}) async {
    if (!appliesTo(g)) return null;
    final (previous, current) = cycles(g.resetFrequency, now);
    final previousEnd = g.resetFrequency.cycleRange(previous).$2;
    final page = await api.items(groupId: g.id, start: previous, end: previousEnd, limit: 1);
    if (page.count == 0 && g.createdAt.year > 1970 && g.createdAt.isAfter(previousEnd)) return null;
    final balance = g.limitAmount + carriedInto(g.id, previous) - page.total;
    return CarryForwardState(
      frequency: g.resetFrequency,
      previousStart: previous,
      currentStart: current,
      balance: (balance * 100).roundToDouble() / 100,
      carried: carried[_key(g.id, current)],
    );
  }

  // An overspend can take this cycle's budget down to nothing, not below.
  static double _amount(FinanceGroupModel g, double balance) => math.max(balance, -g.limitAmount);

  /// Adds last cycle's balance to this cycle's budget.
  Future<void> add(FinanceGroupModel g, CarryForwardState s) async {
    carried[_key(g.id, s.currentStart)] = _amount(g, s.balance);
    await _save();
  }

  /// Takes it back off this cycle's budget.
  Future<void> undo(FinanceGroupModel g, CarryForwardState s) async {
    carried.remove(_key(g.id, s.currentStart));
    await _save();
  }

  bool isAuto(String groupId) => auto.contains(groupId);

  /// Carry forward automatically every cycle (also adds this cycle's now).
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
  /// balance once per cycle. [notify]: tell the screens to reload.
  Future<void> runAuto(List<FinanceGroupModel> groups, {bool notify = true}) async {
    var changed = false;
    for (final g in groups) {
      if (!auto.contains(g.id) || !appliesTo(g)) continue;
      final (_, current) = cycles(g.resetFrequency);
      if (carried.containsKey(_key(g.id, current))) continue;
      try {
        final s = await state(g);
        if (s == null) continue;
        carried[_key(g.id, current)] = _amount(g, s.balance);
        changed = true;
      } catch (_) {
        // Offline: the next check tries again.
      }
    }
    if (changed) await _save(notify: notify);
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

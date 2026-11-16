
import 'finance_period.dart';

enum FinanceGroupType {
  expenses,
  income;

  static FinanceGroupType fromName(String? name) => values.firstWhere(
    (t) => t.name == name,
    orElse: () => FinanceGroupType.expenses,
  );
}

enum BudgetResetFrequency {
  daily,
  weekly,
  monthly,
  yearly,
  // A group budget that never resets: the limit covers all of the
  // group's spending. Only for groups, never a repeat frequency.
  none;

  static BudgetResetFrequency fromName(String? name) => values.firstWhere(
    (r) => r.name == name,
    orElse: () => BudgetResetFrequency.monthly,
  );
}

// Simple whole-number multipliers between reset cadences — not derived
// from exact day counts (e.g. weekly→monthly is a flat x4, not 30/7),
// matching how budgets are colloquially talked about ("$100/week" ≈
// "$400/month").
const Map<BudgetResetFrequency, Map<BudgetResetFrequency, double>>
_kFrequencyMultipliers = {
  BudgetResetFrequency.daily: {
    BudgetResetFrequency.daily: 1,
    BudgetResetFrequency.weekly: 7,
    BudgetResetFrequency.monthly: 30,
    BudgetResetFrequency.yearly: 365,
  },
  BudgetResetFrequency.weekly: {
    BudgetResetFrequency.daily: 1 / 7,
    BudgetResetFrequency.weekly: 1,
    BudgetResetFrequency.monthly: 4,
    BudgetResetFrequency.yearly: 52,
  },
  BudgetResetFrequency.monthly: {
    BudgetResetFrequency.daily: 1 / 30,
    BudgetResetFrequency.weekly: 1 / 4,
    BudgetResetFrequency.monthly: 1,
    BudgetResetFrequency.yearly: 12,
  },
  BudgetResetFrequency.yearly: {
    BudgetResetFrequency.daily: 1 / 365,
    BudgetResetFrequency.weekly: 1 / 52,
    BudgetResetFrequency.monthly: 1 / 12,
    BudgetResetFrequency.yearly: 1,
  },
};

extension BudgetResetFrequencyScaling on BudgetResetFrequency {
  /// Rough length of one budget cycle in days, for counting cycles.
  int get cycleDays => switch (this) {
    BudgetResetFrequency.daily => 1,
    BudgetResetFrequency.weekly => 7,
    BudgetResetFrequency.monthly => 30,
    BudgetResetFrequency.yearly => 365,
    BudgetResetFrequency.none => 1 << 30,
  };

  /// How many calendar budget cycles run from the one holding [first]
  /// through the one holding [last], both counted (e.g. monthly from
  /// 20 Aug to 3 Oct is 3: Aug, Sep, Oct).
  int cyclesBetween(DateTime first, DateTime last) {
    if (last.isBefore(first)) return 1;
    final a = cycleRange(first).$1, b = cycleRange(last).$1;
    return switch (this) {
      BudgetResetFrequency.daily =>
        DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays + 1,
      BudgetResetFrequency.weekly =>
        DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays ~/ 7 + 1,
      BudgetResetFrequency.monthly => (b.year - a.year) * 12 + b.month - a.month + 1,
      BudgetResetFrequency.yearly => b.year - a.year + 1,
      BudgetResetFrequency.none => 1,
    };
  }

  /// The calendar budget cycle that contains [anchor]: its day, its
  /// week (Monday first), month or year. A budget that never resets
  /// has one cycle covering all time.
  (DateTime, DateTime) cycleRange(DateTime anchor) {
    final day = DateTime(anchor.year, anchor.month, anchor.day);
    DateTime endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);
    switch (this) {
      case BudgetResetFrequency.daily:
        return (day, endOfDay(day));
      case BudgetResetFrequency.weekly:
        final start = day.subtract(Duration(days: day.weekday - 1));
        return (start, endOfDay(start.add(const Duration(days: 6))));
      case BudgetResetFrequency.monthly:
        return (
          DateTime(day.year, day.month, 1),
          endOfDay(DateTime(day.year, day.month + 1, 0)),
        );
      case BudgetResetFrequency.yearly:
        return (DateTime(day.year, 1, 1), endOfDay(DateTime(day.year, 12, 31)));
      case BudgetResetFrequency.none:
        return (kAllTimeStart, DateTime(9999, 12, 31, 23, 59, 59));
    }
  }

  /// Multiplier to convert an amount set at this cadence into the
  /// equivalent amount at [target]'s cadence (e.g. weekly.multiplierTo
  /// (monthly) == 4).
  double multiplierTo(BudgetResetFrequency target) =>
      _kFrequencyMultipliers[this]![target]!;
}

class FinanceGroupModel {
  final String id; // ID on nestiy.com
  final String groupCode; // e.g. "NST-8829-XJ"
  final String name;
  final FinanceGroupType type;
  final String currency;
  final double limitAmount;
  final BudgetResetFrequency resetFrequency;
  final String? iconId; // FinanceCategory.id
  // User-chosen position on the Finance tab (drag to reorder). Null for
  // groups never reordered — those sort after ordered ones, by name.
  // Set by FinanceController.reorderGroups (finance.php groups_reorder);
  // editing a group keeps its place.
  final int? sortOrder;
  final bool isActive;

  /// Closed by this user: shown grey, and hidden unless "Show closed" is on.
  final bool closed;

  /// Shared with other Nestiy accounts (finance_shared.php on nestiy.com).
  final bool shared;
  final int ownerId;
  final bool isOwner;

  /// Everyone in a shared group, the owner first.
  final List<GroupMember> members;

  /// This user gets an email when someone adds to the shared group.
  final bool emailNotify;
  final DateTime createdAt;
  final DateTime updatedAt;

  const FinanceGroupModel({
    required this.id,
    required this.groupCode,
    required this.name,
    required this.type,
    required this.currency,
    required this.limitAmount,
    required this.resetFrequency,
    this.iconId,
    this.sortOrder,
    this.isActive = true,
    this.closed = false,
    this.shared = false,
    this.ownerId = 0,
    this.isOwner = true,
    this.members = const [],
    this.emailNotify = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The member called [id] in a shared group, if they're still in it.
  GroupMember? member(int id) {
    for (final m in members) {
      if (m.id == id) return m;
    }
    return null;
  }

  FinanceGroupModel copyWith({bool? closed, bool? emailNotify, List<GroupMember>? members}) => FinanceGroupModel(
    id: id,
    groupCode: groupCode,
    name: name,
    type: type,
    currency: currency,
    limitAmount: limitAmount,
    resetFrequency: resetFrequency,
    iconId: iconId,
    sortOrder: sortOrder,
    isActive: isActive,
    closed: closed ?? this.closed,
    shared: shared,
    ownerId: ownerId,
    isOwner: isOwner,
    members: members ?? this.members,
    emailNotify: emailNotify ?? this.emailNotify,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// From the nestiy.com API (finance.php).
  factory FinanceGroupModel.fromJson(Map<String, dynamic> j) => FinanceGroupModel(
    id: j['id'] as String,
    groupCode: (j['groupCode'] as String?) ?? '',
    name: (j['name'] as String?) ?? '',
    type: FinanceGroupType.fromName(j['type'] as String?),
    currency: (j['currency'] as String?) ?? 'USD',
    limitAmount: (j['limitAmount'] as num?)?.toDouble() ?? 0,
    resetFrequency: BudgetResetFrequency.fromName(j['resetFrequency'] as String?),
    iconId: j['iconId'] as String?,
    sortOrder: (j['sortOrder'] as num?)?.toInt(),
    closed: j['closed'] == true,
    shared: j['shared'] == true,
    ownerId: (j['ownerId'] as num?)?.toInt() ?? 0,
    isOwner: j['isOwner'] != false,
    members: [
      for (final m in (j['members'] as List? ?? const []))
        if (m is Map) GroupMember.fromJson(m.cast<String, dynamic>()),
    ],
    emailNotify: j['emailNotify'] != false,
    createdAt: DateTime.fromMillisecondsSinceEpoch((j['createdAt'] as num?)?.toInt() ?? 0),
    updatedAt: DateTime.fromMillisecondsSinceEpoch((j['updatedAt'] as num?)?.toInt() ?? 0),
  );

  /// When the group began: its creation, or its first transaction if
  /// that's earlier (transactions can be dated before the group was made,
  /// or come from before a move between apps).
  DateTime startedAt(DateTime? firstTransaction) {
    final created = createdAt.year > 1970 ? createdAt : null;
    if (firstTransaction == null) return created ?? DateTime.now();
    if (created == null || firstTransaction.isBefore(created)) return firstTransaction;
    return created;
  }

  /// True when [period] is at least as long as this group's budget
  /// cycle (a monthly budget viewed by month or year, any budget under
  /// All), so the scaled limit is made of whole, real budgets. When it
  /// is shorter (a yearly budget viewed by month) the scaled limit is
  /// only a share of the real budget. Never true for a budget that
  /// never resets, whose real budget is always its whole limit.
  bool budgetFitsIn(FinancePeriod period) {
    if (resetFrequency == BudgetResetFrequency.none) return false;
    if (period == FinancePeriod.all) return true;
    final target = switch (period) {
      FinancePeriod.weekly => BudgetResetFrequency.weekly,
      FinancePeriod.monthly => BudgetResetFrequency.monthly,
      _ => BudgetResetFrequency.yearly,
    };
    return resetFrequency.multiplierTo(target) >= 1;
  }

  /// [limitAmount] rescaled from this group's own [resetFrequency] to
  /// match the currently-selected reporting [period] — e.g. a $100/week
  /// limit shows as $400 while viewing "Monthly". Under [FinancePeriod.
  /// all], one budget per cycle since the group was created. A budget
  /// that never resets stays its whole [limitAmount].
  ///
  /// If the group was created partway through the viewed [period] (a
  /// weekly budget viewed under "Monthly", a monthly budget viewed
  /// under "Yearly", etc.), a flat multiplier overstates it — the
  /// group didn't have that many of its own budget cycles yet. This
  /// scales down to only the cycles active since [periodStart]'s
  /// [createdAt], never below 0 and never above the flat amount. A
  /// group that already existed for the whole period (the common
  /// case) is unaffected.
  double scaledLimitAmount({
    required FinancePeriod period,
    required DateTime periodStart,
    DateTime? firstTransaction,
  }) {
    // A budget that never resets is one amount for all time.
    if (resetFrequency == BudgetResetFrequency.none) return limitAmount;
    // All: one budget for each calendar cycle from the group's start
    // (its creation or its first transaction, whichever is earlier)
    // through today.
    if (period == FinancePeriod.all) {
      return limitAmount * resetFrequency.cyclesBetween(startedAt(firstTransaction), DateTime.now());
    }
    final target = period == FinancePeriod.weekly
        ? BudgetResetFrequency.weekly
        : period == FinancePeriod.monthly
        ? BudgetResetFrequency.monthly
        : BudgetResetFrequency.yearly;
    final fullAmount = limitAmount * resetFrequency.multiplierTo(target);
    final began = startedAt(firstTransaction);

    if (!began.isAfter(periodStart)) return fullAmount;
    final periodEnd = _periodEnd(period, periodStart);
    if (began.isAfter(periodEnd)) return 0;

    // Calendar-month granularity for the yearly view: a year cleanly
    // divides into named months (Jan..Dec), so count those directly
    // rather than approximating with ~30-day chunks — that
    // approximation drifts enough across a full year (28-31 day
    // months) to matter, unlike the shorter periods below.
    if (period == FinancePeriod.yearly &&
        resetFrequency == BudgetResetFrequency.monthly) {
      // Creation month counts as active (e.g. created in June → June
      // through December = 7 of 12 months).
      final monthsActive = 13 - began.month;
      return fullAmount * monthsActive / 12;
    }

    // Everything else: coarse whole-cycle counting, sized from
    // creation forward — e.g. a weekly budget's first "week" runs
    // creation day..+6, not aligned to any calendar week. Quantized to
    // whole cycles (not exact-date precision), then clamped so a
    // period that's slightly longer than an exact multiple of the
    // cycle (e.g. a 30/31-day month vs. 4 even 7-day weeks) never
    // reports more than the flat amount.
    final cycleDays = resetFrequency.cycleDays;
    final activeDays = periodEnd.difference(began).inDays + 1;
    final cyclesActive = (activeDays / cycleDays).ceil();
    final cyclesPerPeriod = resetFrequency.multiplierTo(target);
    return fullAmount * (cyclesActive / cyclesPerPeriod).clamp(0, 1);
  }

  // Mirrors FinanceController's own _periodEnd — the period's actual
  // last day, unlike FinancePeriod.range()'s offset-0 "now" cap.
  DateTime _periodEnd(FinancePeriod period, DateTime periodStart) {
    switch (period) {
      case FinancePeriod.weekly:
        return periodStart.add(const Duration(days: 6));
      case FinancePeriod.monthly:
        return DateTime(periodStart.year, periodStart.month + 1, 0);
      case FinancePeriod.yearly:
        return DateTime(periodStart.year, 12, 31);
      case FinancePeriod.all:
        return DateTime.now();
    }
  }
}

/// A person in a shared group.
class GroupMember {
  const GroupMember({required this.id, required this.name, this.isOwner = false});

  final int id;
  final String name;
  final bool isOwner;

  factory GroupMember.fromJson(Map<String, dynamic> j) => GroupMember(
    id: (j['id'] as num?)?.toInt() ?? 0,
    name: (j['name'] as String?) ?? '',
    isOwner: j['isOwner'] == true,
  );
}

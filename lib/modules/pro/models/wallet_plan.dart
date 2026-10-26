/// The account's plan as nestiy.com reports it (`finance.php?action=plan`).
/// One plan covers every Nestiy product: Pro bought here is Pro on the website
/// and in the other apps too.
class WalletPlan {
  const WalletPlan({
    required this.id,
    required this.name,
    required this.paid,
    required this.unlimited,
    this.expiresAt,
    this.limits = const WalletLimits(),
    this.usage = const WalletUsage(),
  });

  final String id;
  final String name;
  final bool paid;
  final bool unlimited;
  final DateTime? expiresAt;
  final WalletLimits limits;
  final WalletUsage usage;

  bool get isPro => paid || unlimited;

  factory WalletPlan.fromJson(Map<String, dynamic> j) {
    final usage = j['usage'] is Map ? (j['usage'] as Map)['wallet'] : null;
    return WalletPlan(
      id: (j['id'] as String?) ?? 'free',
      name: (j['name'] as String?) ?? 'Free',
      paid: j['paid'] == true,
      unlimited: j['unlimited'] == true,
      expiresAt: j['expiresAt'] is num ? DateTime.fromMillisecondsSinceEpoch((j['expiresAt'] as num).toInt()) : null,
      limits: j['limits'] is Map ? WalletLimits.fromJson((j['limits'] as Map).cast<String, dynamic>()) : const WalletLimits(),
      usage: usage is Map ? WalletUsage.fromJson(usage.cast<String, dynamic>()) : const WalletUsage(),
    );
  }
}

/// My Wallet's limits; null means no limit.
class WalletLimits {
  const WalletLimits({this.recurring, this.perDay, this.autoPerMonth});

  /// Active recurring transactions of each type (expenses and income counted apart).
  final int? recurring;

  /// New transactions a day, expenses and income together.
  final int? perDay;

  /// Transactions added from bank emails a month.
  final int? autoPerMonth;

  bool get none => recurring == null && perDay == null && autoPerMonth == null;

  static int? _n(dynamic v) => v is num ? v.toInt() : null;

  factory WalletLimits.fromJson(Map<String, dynamic> j) =>
      WalletLimits(recurring: _n(j['walletRecurring']), perDay: _n(j['walletPerDay']), autoPerMonth: _n(j['walletAutoPerMonth']));
}

class WalletUsage {
  const WalletUsage({this.today = 0, this.autoThisMonth = 0, this.recurringExpenses = 0, this.recurringIncome = 0});

  final int today;
  final int autoThisMonth;
  final int recurringExpenses;
  final int recurringIncome;

  factory WalletUsage.fromJson(Map<String, dynamic> j) {
    final r = j['recurring'] is Map ? (j['recurring'] as Map) : const {};
    int n(dynamic v) => v is num ? v.toInt() : 0;
    return WalletUsage(
      today: n(j['today']),
      autoThisMonth: n(j['autoThisMonth']),
      recurringExpenses: n(r['expenses']),
      recurringIncome: n(r['income']),
    );
  }
}

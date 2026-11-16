import '../../finance/models/finance_group_model.dart';

/// Whether a transaction is money coming in (+) or going out (-), as people
/// read it. Expenses go out and income comes in; a negative amount goes the
/// other way: cash back into an expenses group, or a deduction from income.
bool isMoneyIn(FinanceGroupType type, double amount) =>
    type == FinanceGroupType.income ? amount >= 0 : amount < 0;

/// "+" or "-" for [isMoneyIn].
String moneySign(FinanceGroupType type, double amount) => isMoneyIn(type, amount) ? '+' : '-';

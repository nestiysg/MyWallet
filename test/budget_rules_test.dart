import 'package:flutter_test/flutter_test.dart';
import 'package:my_wallet/modules/finance/models/finance_group_model.dart';
import 'package:my_wallet/modules/finance/models/finance_group_summary.dart';
import 'package:my_wallet/modules/finance/models/finance_period.dart';

FinanceGroupModel _group(BudgetResetFrequency reset, {double limit = 1200}) => FinanceGroupModel(
  id: 'g1',
  groupCode: 'FGR-1',
  name: 'Food',
  type: FinanceGroupType.expenses,
  currency: 'SGD',
  limitAmount: limit,
  resetFrequency: reset,
  createdAt: DateTime(2020),
  updatedAt: DateTime(2020),
);

void main() {
  group('budget periods', () {
    test('a yearly budget does not fit in a month, a monthly one does', () {
      expect(_group(BudgetResetFrequency.yearly).budgetFitsIn(FinancePeriod.monthly), isFalse);
      expect(_group(BudgetResetFrequency.monthly).budgetFitsIn(FinancePeriod.monthly), isTrue);
      expect(_group(BudgetResetFrequency.monthly).budgetFitsIn(FinancePeriod.weekly), isFalse);
      expect(_group(BudgetResetFrequency.yearly).budgetFitsIn(FinancePeriod.all), isTrue);
      expect(_group(BudgetResetFrequency.none).budgetFitsIn(FinancePeriod.all), isFalse);
    });

    test('a budget that never resets is its whole limit in any view', () {
      final g = _group(BudgetResetFrequency.none, limit: 500);
      for (final p in FinancePeriod.values) {
        expect(g.scaledLimitAmount(period: p, periodStart: DateTime(2026, 10)), 500);
      }
    });

    test('cycle ranges are calendar periods', () {
      final anchor = DateTime(2026, 10, 15);
      expect(BudgetResetFrequency.yearly.cycleRange(anchor).$1, DateTime(2026));
      expect(BudgetResetFrequency.monthly.cycleRange(anchor).$2, DateTime(2026, 10, 31, 23, 59, 59));
      expect(BudgetResetFrequency.weekly.cycleRange(anchor).$1, DateTime(2026, 10, 12));
    });

    test('All runs from day one to today, and future months have whole ranges', () {
      expect(FinancePeriod.all.range().$1, kAllTimeStart);
      final (start, end) = FinancePeriod.monthly.range(offset: 1);
      expect(end, FinancePeriod.monthly.fullEnd(offset: 1));
      expect(start.day, 1);
    });
  });

  group('alarms and warnings', () {
    test('a monthly budget viewed by week only warns when the week’s share is used up', () {
      final s = FinanceGroupSummary(
        group: _group(BudgetResetFrequency.monthly, limit: 700),
        spent: 200,
        scaledLimit: 175,
        isVirtual: true,
      );
      expect(s.isOverBudget, isFalse);
      expect(s.needsWarning, isTrue);
      expect(s.isOver, isTrue);
    });

    test('the same budget viewed by month is an alarm', () {
      final s = FinanceGroupSummary(
        group: _group(BudgetResetFrequency.monthly, limit: 700),
        spent: 723,
        scaledLimit: 700,
      );
      expect(s.isOverBudget, isTrue);
      expect(s.needsWarning, isFalse);
    });

    test('a real budget going over with what is still due this month is an alarm', () {
      final s = FinanceGroupSummary(
        group: _group(BudgetResetFrequency.monthly, limit: 700),
        spent: 500,
        scaledLimit: 700,
        upcoming: 390,
      );
      expect(s.isOverBudget, isTrue);
      expect(s.needsWarning, isFalse);
      expect(s.diff, 190);
    });

    test('90% of a real budget with what is still due only warns', () {
      final s = FinanceGroupSummary(
        group: _group(BudgetResetFrequency.monthly, limit: 700),
        spent: 500,
        scaledLimit: 700,
        upcoming: 150,
      );
      expect(s.isOverBudget, isFalse);
      expect(s.needsWarning, isTrue);
    });

    test('a budget that never resets is judged on all its spending', () {
      final s = FinanceGroupSummary(
        group: _group(BudgetResetFrequency.none, limit: 500),
        spent: 50,
        scaledLimit: 500,
        allTimeSpent: 520,
      );
      expect(s.isOverBudget, isTrue);
    });

    test('90% of a budget warns, less does not', () {
      final g = _group(BudgetResetFrequency.monthly, limit: 100);
      expect(FinanceGroupSummary(group: g, spent: 90, scaledLimit: 100).needsWarning, isTrue);
      expect(FinanceGroupSummary(group: g, spent: 89, scaledLimit: 100).needsWarning, isFalse);
      expect(FinanceGroupSummary(group: g, spent: 101, scaledLimit: 100).isOverBudget, isTrue);
    });
  });
}

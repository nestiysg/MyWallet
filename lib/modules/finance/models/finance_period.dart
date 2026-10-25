enum FinancePeriod { weekly, monthly, yearly, all }

/// The first day "All" counts from: older than any transaction.
final DateTime kAllTimeStart = DateTime(1970);

extension FinancePeriodRange on FinancePeriod {
  /// The [start, end] date bounds for this period, evaluated against
  /// "now" and shifted by [offset] whole periods (e.g. -1 = last
  /// month, +1 = next month for [FinancePeriod.monthly]). [offset] is
  /// ignored for [FinancePeriod.all]. At [offset] 0 (the current
  /// period), [end] is "now" (a to-date range); for past and future
  /// periods, [end] is that period's actual last day. [FinancePeriod.all]
  /// runs from the first transaction ever up to today.
  (DateTime, DateTime) range({int offset = 0}) {
    final now = DateTime.now();
    switch (this) {
      case FinancePeriod.weekly:
        final currentWeekStart = now.subtract(Duration(days: now.weekday - 1));
        final start = DateTime(
          currentWeekStart.year,
          currentWeekStart.month,
          currentWeekStart.day,
        ).add(Duration(days: 7 * offset));
        final end = offset == 0 ? now : start.add(const Duration(days: 6));
        return (start, _endOfDay(end));
      case FinancePeriod.monthly:
        final start = DateTime(now.year, now.month + offset, 1);
        final end = offset == 0 ? now : DateTime(start.year, start.month + 1, 0);
        return (start, _endOfDay(end));
      case FinancePeriod.yearly:
        final start = DateTime(now.year + offset, 1, 1);
        final end = offset == 0 ? now : DateTime(start.year, 12, 31);
        return (start, _endOfDay(end));
      case FinancePeriod.all:
        return (kAllTimeStart, _endOfDay(now));
    }
  }

  /// The period's actual last day (unlike [range]'s "now" at offset 0).
  /// For [FinancePeriod.all], today.
  DateTime fullEnd({int offset = 0}) {
    final (start, end) = range(offset: offset);
    switch (this) {
      case FinancePeriod.weekly:
        return _endOfDay(start.add(const Duration(days: 6)));
      case FinancePeriod.monthly:
        return _endOfDay(DateTime(start.year, start.month + 1, 0));
      case FinancePeriod.yearly:
        return _endOfDay(DateTime(start.year, 12, 31));
      case FinancePeriod.all:
        return end;
    }
  }

  /// Short phrase for banner/summary copy, e.g. "this week".
  String get label {
    switch (this) {
      case FinancePeriod.weekly:
        return 'this week';
      case FinancePeriod.monthly:
        return 'this month';
      case FinancePeriod.yearly:
        return 'this year';
      case FinancePeriod.all:
        return 'in total';
    }
  }
}

DateTime _endOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59, 59);

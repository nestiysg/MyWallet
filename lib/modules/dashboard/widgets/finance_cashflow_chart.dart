import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../../../shared/widgets/chart_style.dart';
import '../controllers/cashflow_chart_controller.dart';

const _hiddenAmount = '••••';

/// Running income, expenses and cashflow through the selected period, in
/// the app's chart style (ChartStyle): smooth glowing gradient curves with
/// soft gradient fills on a dark grid panel, a ring at today. Tap or drag
/// to read the totals at a day or month. What's still to come is dashed.
class FinanceCashflowChart extends StatefulWidget {
  const FinanceCashflowChart({super.key, required this.currency});

  final String currency;

  @override
  State<FinanceCashflowChart> createState() => _FinanceCashflowChartState();
}

class _FinanceCashflowChartState extends State<FinanceCashflowChart> {
  int? _selected;

  CashflowChartController get _c => Get.find<CashflowChartController>();

  void _select(Offset position, double width, int count) {
    if (count == 0) return;
    // The points run edge to edge (ChartStyle's plot): the nearest one.
    const pad = 12.0;
    final x = (position.dx - pad).clamp(0.0, width - 2 * pad);
    setState(() => _selected = count == 1 ? 0 : (x / (width - 2 * pad) * (count - 1)).round().clamp(0, count - 1));
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final buckets = _c.buckets.toList();
      final unit = _c.unit.value;
      final hidden = _c.hidden.value;
      if (_selected != null && _selected! >= buckets.length) _selected = null;
      final selected = _selected;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 34,
            child: selected == null
                ? const _Legend()
                : _Readout(
                    bucket: buckets[selected],
                    totals: _runningTotals(buckets, selected),
                    unit: unit,
                    currency: widget.currency,
                    hidden: hidden,
                    onClose: () => setState(() => _selected = null),
                  ),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _select(d.localPosition, width, buckets.length),
                onHorizontalDragUpdate: (d) =>
                    _select(d.localPosition, width, buckets.length),
                child: SizedBox(
                  width: width,
                  height: 200,
                  child: _c.isLoading.value
                      ? const Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : CustomPaint(
                          painter: _ChartPainter(
                            buckets: buckets,
                            unit: unit,
                            selected: selected,
                            hidden: hidden,
                          ),
                        ),
                ),
              );
            },
          ),
        ],
      );
    });
  }
}

/// Income and expenses from the start of the period through bucket [upTo],
/// and the cashflow then: all of the period's income (what's still to come
/// too) less what's been spent so far, so it only goes below zero when the
/// period spends more than it earns.
(double, double, double) _runningTotals(List<CashflowBucket> buckets, int upTo) {
  var income = 0.0, expenses = 0.0;
  for (var i = 0; i <= upTo; i++) {
    income += buckets[i].income;
    expenses += buckets[i].expenses;
  }
  return (income, expenses, _periodIncome(buckets) - expenses);
}

double _periodIncome(List<CashflowBucket> buckets) => buckets.fold(0.0, (t, b) => t + b.income);

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget swatch, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        swatch,
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.greyColor),
        ),
      ],
    );
    Widget line(ChartSeries c) => Container(
      width: 16,
      height: 3,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c.start, c.end]),
        borderRadius: BorderRadius.circular(2),
        boxShadow: [BoxShadow(color: c.end.withValues(alpha: 0.5), blurRadius: 4)],
      ),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          item(line(ChartStyle.income), 'Income'),
          item(line(ChartStyle.expenses), 'Expenses'),
          item(line(ChartStyle.cashflow), 'Cashflow'),
        ],
      ),
    );
  }
}

/// The running totals at the tapped day or month, in place of the legend.
class _Readout extends StatelessWidget {
  const _Readout({
    required this.bucket,
    required this.totals,
    required this.unit,
    required this.currency,
    required this.hidden,
    required this.onClose,
  });

  final CashflowBucket bucket;
  final (double, double, double) totals;
  final CashflowUnit unit;
  final String currency;
  final bool hidden;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.compact();
    String amount(double v) => hidden ? _hiddenAmount : '$currency ${money.format(v)}';
    final date = switch (unit) {
      CashflowUnit.day => DateFormat('EEE d MMM').format(bucket.start),
      CashflowUnit.month => DateFormat('MMM yyyy').format(bucket.start),
      CashflowUnit.year => DateFormat('yyyy').format(bucket.start),
    };
    final style = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textColor);
    Widget dot(Color c) => Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.only(right: 4),
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
    );
    return Row(
      children: [
        Text(
          '$date${bucket.isUpcoming ? ' · upcoming' : ''}',
          style: style.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                dot(ChartStyle.income.end),
                Text('In ${amount(totals.$1)}', style: style),
                const SizedBox(width: 10),
                dot(ChartStyle.expenses.end),
                Text('Out ${amount(totals.$2)}', style: style),
                const SizedBox(width: 10),
                dot(ChartStyle.cashflow.end),
                Text('Left ${amount(totals.$3)}', style: style),
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: onClose,
          child: Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Icon(Icons.close_rounded, size: 18, color: AppTheme.greyColor),
          ),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.buckets,
    required this.unit,
    required this.selected,
    required this.hidden,
  });

  final List<CashflowBucket> buckets;
  final CashflowUnit unit;
  final int? selected;
  final bool hidden;

  @override
  void paint(Canvas canvas, Size size) {
    final n = buckets.length;
    final style = ChartStyle.of(size);
    style.paintPanel(canvas);
    final plot = style.plot;

    // Running income and expenses; cashflow is the period's income less what's spent so far.
    final runIncome = <double>[], runExpense = <double>[], runCash = <double>[];
    final income = _periodIncome(buckets);
    var ti = 0.0, te = 0.0;
    for (final b in buckets) {
      ti += b.income;
      te += b.expenses;
      runIncome.add(ti);
      runExpense.add(te);
      runCash.add(income - te);
    }
    final all = [0.0, ...runIncome, ...runExpense, ...runCash];
    var lo = all.reduce(math.min), hi = all.reduce(math.max);
    if (hi - lo < 1) hi = lo + 1;
    final step = ChartStyle.niceStep((hi - lo) / 4);
    lo = (lo / step).floor() * step;
    hi = (hi / step).ceil() * step;
    double y(double v) => plot.bottom - (v - lo) / (hi - lo) * plot.height;
    double x(int i) => n <= 1 ? plot.center.dx : plot.left + plot.width * i / (n - 1);

    final compact = NumberFormat.compact();
    style.paintGrid(
      canvas,
      rows: [for (var v = lo; v <= hi + step / 2; v += step) (y(v), hidden ? '••••' : compact.format(v).toLowerCase())],
      columns: _columns(n, x),
    );
    if (n == 0) return;

    // The last point that isn't still to come (today), or -1.
    var lastPast = buckets.indexWhere((b) => b.isUpcoming) - 1;
    if (lastPast == -2) lastPast = n - 1;

    List<Offset> points(List<double> run) => [for (var i = 0; i < n; i++) Offset(x(i), y(run[i]))];
    final cash = points(runCash);
    style.series(canvas, points(runIncome), ChartStyle.income, solidUpTo: lastPast, fill: false);
    style.series(canvas, points(runExpense), ChartStyle.expenses, solidUpTo: lastPast);
    style.series(canvas, cash, ChartStyle.cashflow, solidUpTo: lastPast, width: 3);

    if (lastPast >= 0) style.marker(canvas, cash[lastPast], ChartStyle.cashflow.end);
    if (selected != null) {
      style.cursor(canvas, x(selected!));
      for (final (run, c) in [(runIncome, ChartStyle.income), (runExpense, ChartStyle.expenses), (runCash, ChartStyle.cashflow)]) {
        style.marker(canvas, Offset(x(selected!), y(run[selected!])), c.end, small: true);
      }
    }
  }

  // X labels: a few, never crowded.
  List<(double, String)> _columns(int n, double Function(int) x) {
    final every = switch (unit) {
      CashflowUnit.day => n <= 7 ? 1 : 7,
      CashflowUnit.month => n <= 12 ? (n <= 6 ? 1 : 3) : (n / 4).ceil(),
      CashflowUnit.year => math.max(1, (n / 5).ceil()),
    };
    return [
      for (var i = 0; i < n; i += every)
        (
          x(i),
          switch (unit) {
            CashflowUnit.day => n <= 7 ? DateFormat('E').format(buckets[i].start) : '${buckets[i].start.day}',
            CashflowUnit.month => n <= 12 ? DateFormat('MMM').format(buckets[i].start) : DateFormat('MMM yy').format(buckets[i].start),
            CashflowUnit.year => '${buckets[i].start.year}',
          },
        ),
    ];
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

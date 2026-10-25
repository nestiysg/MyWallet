import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../controllers/cashflow_chart_controller.dart';

const _hiddenAmount = '••••';

/// Running income, expenses and cashflow through the selected period:
/// glowing lines across the whole card, the cashflow line on top with a
/// soft fill and a ring at today. Tap or drag along it to read the
/// running totals at a day or month. What's still to come is dashed.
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
    final x = position.dx.clamp(0, width - 1);
    setState(() => _selected = (x / width * count).floor().clamp(0, count - 1));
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
                  height: 190,
                  child: _c.isLoading.value && buckets.isEmpty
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
                            income: AppTheme.chartIncome,
                            expense: AppTheme.chartExpense,
                            cashflow: AppTheme.chartCashflow,
                            grid: AppTheme.dividerColor,
                            label: AppTheme.greyColor,
                            surface: AppTheme.white,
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

/// Income, expenses and cashflow from the start of the period through
/// bucket [upTo].
(double, double, double) _runningTotals(List<CashflowBucket> buckets, int upTo) {
  var income = 0.0, expenses = 0.0;
  for (var i = 0; i <= upTo; i++) {
    income += buckets[i].income;
    expenses += buckets[i].expenses;
  }
  return (income, expenses, income - expenses);
}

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
    Widget line(Color c) => Container(
      width: 14,
      height: 2.5,
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(2),
        boxShadow: [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 4)],
      ),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          item(line(AppTheme.chartIncome), 'Income'),
          item(line(AppTheme.chartExpense), 'Expenses'),
          item(line(AppTheme.chartCashflow), 'Cashflow'),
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
                dot(AppTheme.chartIncome),
                Text('In ${amount(totals.$1)}', style: style),
                const SizedBox(width: 10),
                dot(AppTheme.chartExpense),
                Text('Out ${amount(totals.$2)}', style: style),
                const SizedBox(width: 10),
                dot(AppTheme.chartCashflow),
                Text('Net ${amount(totals.$3)}', style: style),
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
    required this.income,
    required this.expense,
    required this.cashflow,
    required this.grid,
    required this.label,
    required this.surface,
  });

  static const _topInset = 14.0;
  static const _bottomInset = 22.0;

  final List<CashflowBucket> buckets;
  final CashflowUnit unit;
  final int? selected;
  final bool hidden;
  final Color income;
  final Color expense;
  final Color cashflow;
  final Color grid;
  final Color label;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final n = buckets.length;
    final plot = Rect.fromLTRB(0, _topInset, size.width, size.height - _bottomInset);
    final labelStyle = TextStyle(
      fontFamily: 'Manrope',
      color: label,
      fontSize: 11,
      fontWeight: FontWeight.w500,
    );

    // Running totals at the end of each bucket, drawn at its middle.
    final runIncome = <double>[], runExpense = <double>[], runCash = <double>[];
    var ti = 0.0, te = 0.0;
    for (final b in buckets) {
      ti += b.income;
      te += b.expenses;
      runIncome.add(ti);
      runExpense.add(te);
      runCash.add(ti - te);
    }
    if (n == 0) runIncome.add(0);
    final all = [...runIncome, ...runExpense, ...runCash];
    var lo = all.reduce(math.min), hi = all.reduce(math.max);
    if (hi - lo < 1) hi = lo + 1;
    final step = _nice((hi - lo) / 4);
    lo = (lo / step).floor() * step;
    hi = (hi / step).ceil() * step;
    double y(double v) => plot.bottom - (v - lo) / (hi - lo) * plot.height;
    double x(int i) => n == 0 ? plot.left : plot.left + plot.width * (i + 0.5) / n;

    // Faint horizontal grid with its amount just above each line, left.
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    final compact = NumberFormat.compact();
    for (var v = lo; v <= hi + step / 2; v += step) {
      final gy = y(v);
      canvas.drawLine(Offset(plot.left, gy), Offset(plot.right, gy), gridPaint);
      if (gy - plot.top < 12 && v != hi) continue;
      _text(
        canvas,
        hidden ? '••••' : compact.format(v).toLowerCase(),
        Offset(plot.left, gy - 2),
        labelStyle,
        above: true,
      );
    }
    if (n == 0) return;

    // The last point that isn't still to come (today), or -1.
    var lastPast = buckets.indexWhere((b) => b.isUpcoming) - 1;
    if (lastPast == -2) lastPast = n - 1;

    List<Offset> points(List<double> run) => [for (var i = 0; i < n; i++) Offset(x(i), y(run[i]))];
    final cashPoints = points(runCash);

    // Soft fill under the cashflow line, fading downwards.
    final area = Path()..moveTo(cashPoints.first.dx, plot.bottom);
    for (final p in cashPoints.take(lastPast + 1)) {
      area.lineTo(p.dx, p.dy);
    }
    area
      ..lineTo(cashPoints[math.max(lastPast, 0)].dx, plot.bottom)
      ..close();
    if (lastPast >= 0) {
      canvas.drawPath(
        area,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, plot.top),
            Offset(0, plot.bottom),
            [cashflow.withValues(alpha: 0.22), cashflow.withValues(alpha: 0)],
          ),
      );
    }

    _glowLine(canvas, points(runIncome), lastPast, income, 1.8);
    _glowLine(canvas, points(runExpense), lastPast, expense, 1.8);
    _glowLine(canvas, cashPoints, lastPast, cashflow, 2.4);

    // A ring at today on the cashflow line.
    if (lastPast >= 0) {
      final ring = cashPoints[lastPast];
      canvas.drawCircle(
        ring,
        7,
        Paint()
          ..color = cashflow.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(ring, 5.5, Paint()..color = surface);
      canvas.drawCircle(
        ring,
        5.5,
        Paint()
          ..color = cashflow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }

    if (selected != null) {
      final sx = x(selected!);
      canvas.drawLine(
        Offset(sx, plot.top),
        Offset(sx, plot.bottom),
        Paint()
          ..color = label.withValues(alpha: 0.5)
          ..strokeWidth = 1,
      );
      for (final (run, c) in [(runIncome, income), (runExpense, expense), (runCash, cashflow)]) {
        final p = Offset(sx, y(run[selected!]));
        canvas.drawCircle(p, 5, Paint()..color = surface);
        canvas.drawCircle(p, 3.5, Paint()..color = c);
      }
    }

    // X labels: a few, never crowded.
    final every = switch (unit) {
      CashflowUnit.day => n <= 7 ? 1 : 7,
      CashflowUnit.month => n <= 12 ? (n <= 6 ? 1 : 3) : (n / 4).ceil(),
      CashflowUnit.year => math.max(1, (n / 5).ceil()),
    };
    for (var i = 0; i < n; i += every) {
      final d = buckets[i].start;
      final text = switch (unit) {
        CashflowUnit.day => n <= 7 ? DateFormat('E').format(d) : '${d.day}',
        CashflowUnit.month => n <= 12 ? DateFormat('MMM').format(d) : DateFormat('MMM yy').format(d),
        CashflowUnit.year => '${d.year}',
      };
      _text(canvas, text, Offset(x(i), size.height - 9), labelStyle, center: true);
    }
  }

  // A line with a soft glow under it, solid through [lastPast] and
  // dashed after it (what's still to come).
  static void _glowLine(Canvas canvas, List<Offset> pts, int lastPast, Color color, double width) {
    final solid = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i <= lastPast && i < pts.length; i++) {
      solid.lineTo(pts[i].dx, pts[i].dy);
    }
    final glow = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width + 4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(solid, glow);
    canvas.drawPath(solid, line);
    final faded = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    for (var i = math.max(lastPast, 0); i < pts.length - 1; i++) {
      _dashed(canvas, pts[i], pts[i + 1], faded);
    }
  }

  // A round step: 1, 2, 2.5 or 5 times a power of ten.
  static double _nice(double v) {
    if (v <= 0) return 1;
    final p = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    for (final m in [1.0, 2.0, 2.5, 5.0, 10.0]) {
      if (v <= m * p) return m * p;
    }
    return 10 * p;
  }

  static void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0, gap = 3.0;
    final length = (b - a).distance;
    if (length == 0) return;
    final dir = (b - a) / length;
    for (var d = 0.0; d < length; d += dash + gap) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, length), paint);
    }
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset at,
    TextStyle style, {
    bool center = false,
    bool above = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final dx = center ? at.dx - tp.width / 2 : at.dx;
    final dy = above ? at.dy - tp.height : at.dy - tp.height / 2;
    tp.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

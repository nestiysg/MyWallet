import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../theme/app_theme.dart';
import '../controllers/cashflow_chart_controller.dart';

const _hiddenAmount = '••••';

/// Income (bars up), expenses (bars down) and the running cashflow (a
/// line) for the selected period, across the whole card. Tap or drag
/// along it to see one day's or month's numbers. Days still to come
/// are drawn lighter, with the cashflow line dashed.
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
    final plotWidth = width - _ChartPainter.leftInset;
    final x = (position.dx - _ChartPainter.leftInset).clamp(0, plotWidth - 1);
    setState(() => _selected = (x / plotWidth * count).floor().clamp(0, count - 1));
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
                    cashflow: _runningCashflow(buckets, selected),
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
                            highlight: AppTheme.greyTint2,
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

double _runningCashflow(List<CashflowBucket> buckets, int upTo) {
  var total = 0.0;
  for (var i = 0; i <= upTo; i++) {
    total += buckets[i].income - buckets[i].expenses;
  }
  return total;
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
    Widget bar(Color c) => Container(
      width: 8,
      height: 12,
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          item(bar(AppTheme.chartIncome), 'Income'),
          item(bar(AppTheme.chartExpense), 'Expenses'),
          item(
            Container(
              width: 14,
              height: 2.5,
              decoration: BoxDecoration(
                color: AppTheme.chartCashflow,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            'Cashflow',
          ),
        ],
      ),
    );
  }
}

/// The tapped day's or month's numbers, in place of the legend.
class _Readout extends StatelessWidget {
  const _Readout({
    required this.bucket,
    required this.cashflow,
    required this.unit,
    required this.currency,
    required this.hidden,
    required this.onClose,
  });

  final CashflowBucket bucket;
  final double cashflow;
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
                Text('+${amount(bucket.income)}', style: style),
                const SizedBox(width: 10),
                dot(AppTheme.chartExpense),
                Text('-${amount(bucket.expenses)}', style: style),
                const SizedBox(width: 10),
                dot(AppTheme.chartCashflow),
                Text(amount(cashflow), style: style),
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
    required this.highlight,
    required this.surface,
  });

  /// Room for the amounts on the left.
  static const leftInset = 40.0;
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
  final Color highlight;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final n = buckets.length;
    final plot = Rect.fromLTRB(leftInset, 6, size.width, size.height - _bottomInset);

    // Running cashflow after each bar.
    final running = <double>[];
    var total = 0.0;
    for (final b in buckets) {
      total += b.income - b.expenses;
      running.add(total);
    }

    var top = 0.0, bottom = 0.0;
    for (var i = 0; i < n; i++) {
      top = math.max(top, math.max(buckets[i].income, running[i]));
      bottom = math.min(bottom, math.min(-buckets[i].expenses, running[i]));
    }
    if (top == 0 && bottom == 0) top = 1;
    top = _nice(top);
    bottom = bottom < 0 ? -_nice(-bottom) : 0;
    double y(double v) => plot.bottom - (v - bottom) / (top - bottom) * plot.height;
    final zero = y(0);

    final labelStyle = TextStyle(
      fontFamily: 'Manrope',
      color: label,
      fontSize: 10,
      fontWeight: FontWeight.w500,
    );
    final compact = NumberFormat.compact();

    // Recessive grid: top, zero line, bottom.
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final v in {top, bottom}) {
      if (v == 0) continue;
      _dashed(canvas, Offset(plot.left, y(v)), Offset(plot.right, y(v)), gridPaint);
    }
    canvas.drawLine(Offset(plot.left, zero), Offset(plot.right, zero), gridPaint..strokeWidth = 1.2);
    for (final v in {top, 0.0, bottom}) {
      _text(
        canvas,
        hidden ? (v == 0 ? '0' : _hiddenAmount) : compact.format(v),
        Offset(leftInset - 6, y(v)),
        labelStyle,
        alignRight: true,
      );
    }
    if (n == 0) return;

    final slot = plot.width / n;
    final barWidth = math.min(16.0, math.max(2.0, slot * 0.62));
    final radius = Radius.circular(math.min(4, barWidth / 2));

    if (selected != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(plot.left + slot * selected!, plot.top, slot, plot.height),
          const Radius.circular(6),
        ),
        Paint()..color = highlight,
      );
    }

    for (var i = 0; i < n; i++) {
      final b = buckets[i];
      final cx = plot.left + slot * (i + 0.5);
      final alpha = b.isUpcoming ? 0.4 : 1.0;
      // 1px off the zero line, rounded at the data end only.
      if (b.income > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(cx - barWidth / 2, y(b.income), cx + barWidth / 2, zero - 1),
            topLeft: radius,
            topRight: radius,
          ),
          Paint()..color = income.withValues(alpha: alpha),
        );
      }
      if (b.expenses > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(cx - barWidth / 2, zero + 1, cx + barWidth / 2, y(-b.expenses)),
            bottomLeft: radius,
            bottomRight: radius,
          ),
          Paint()..color = expense.withValues(alpha: alpha),
        );
      }
    }

    // Running cashflow: solid up to today, dashed for what's to come.
    final linePaint = Paint()
      ..color = cashflow
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset point(int i) => Offset(plot.left + slot * (i + 0.5), y(running[i]));
    final past = Path();
    var pastLast = -1;
    for (var i = 0; i < n && !buckets[i].isUpcoming; i++) {
      i == 0 ? past.moveTo(point(i).dx, point(i).dy) : past.lineTo(point(i).dx, point(i).dy);
      pastLast = i;
    }
    if (pastLast == 0) {
      canvas.drawCircle(point(0), 2, linePaint..style = PaintingStyle.fill);
      linePaint.style = PaintingStyle.stroke;
    } else if (pastLast > 0) {
      canvas.drawPath(past, linePaint);
    }
    for (var i = math.max(pastLast, 0); i < n - 1; i++) {
      _dashed(canvas, point(i), point(i + 1), linePaint);
    }
    if (selected != null) {
      final p = point(selected!);
      canvas.drawCircle(p, 6, Paint()..color = surface);
      canvas.drawCircle(p, 4, Paint()..color = cashflow);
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
      _text(canvas, text, Offset(plot.left + slot * (i + 0.5), size.height - 9), labelStyle, center: true);
    }
  }

  // A round number at or above v: 1, 2, 2.5 or 5 times a power of ten.
  static double _nice(double v) {
    if (v <= 0) return 0;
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
    bool alignRight = false,
    bool center = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    final dx = alignRight ? at.dx - tp.width : (center ? at.dx - tp.width / 2 : at.dx);
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_ChartPainter old) => true;
}

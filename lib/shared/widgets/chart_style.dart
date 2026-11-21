import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// One line's colours: its stroke runs from [start] (left) to [end] (right).
class ChartSeries {
  const ChartSeries(this.start, this.end);

  final Color start;
  final Color end;
}

/// My Wallet's chart look, for every graph in the app (owner's reference,
/// Nov 2026): a panel with a fine grid (white in the light theme, dark navy
/// in the dark theme), smooth curves with a colour gradient along them and
/// a soft glow, gradient fills fading down under them, and glowing ring
/// markers.
class ChartStyle {
  ChartStyle._(this.size, this.plot);

  static const income = ChartSeries(Color(0xFF38BDF8), Color(0xFF34D399)); // sky blue → green
  static const expenses = ChartSeries(Color(0xFFFFB547), Color(0xFFFF4D8D)); // orange → pink
  static const cashflow = ChartSeries(Color(0xFF7C4DFF), Color(0xFFE040FB)); // violet → magenta

  static bool get _dark => AppTheme.isDark;
  static Color get _panelTop => _dark ? const Color(0xFF30344A) : Colors.white;
  static Color get _panelBottom => _dark ? const Color(0xFF1E2130) : Colors.white;
  static Color get _grid => _dark ? const Color(0x1FFFFFFF) : const Color(0x14212B45);
  static Color get _label => _dark ? const Color(0xFF9AA3B8) : const Color(0xFF7A8499);
  static const radius = 16.0;
  static const _pad = EdgeInsets.fromLTRB(12, 14, 12, 24);

  final Size size;

  /// Where the lines go, inside the panel's padding.
  final Rect plot;

  factory ChartStyle.of(Size size) => ChartStyle._(
    size,
    Rect.fromLTRB(_pad.left, _pad.top, size.width - _pad.right, size.height - _pad.bottom),
  );

  static TextStyle get _labelStyle => TextStyle(fontFamily: 'Manrope', color: _label, fontSize: 10.5, fontWeight: FontWeight.w600);

  void paintPanel(Canvas canvas) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(radius));
    canvas.drawRRect(
      r,
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [_panelTop, _panelBottom]),
    );
    if (!_dark) {
      canvas.drawRRect(
        r.deflate(0.5),
        Paint()
          ..color = const Color(0x1A212B45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
    canvas.clipRRect(r);
  }

  /// Horizontal lines with their amounts ([rows]: y and label), and a vertical
  /// line with its label under the panel's plot at each of [columns].
  void paintGrid(Canvas canvas, {required List<(double, String)> rows, required List<(double, String)> columns}) {
    final line = Paint()
      ..color = _grid
      ..strokeWidth = 1;
    for (final (y, text) in rows) {
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), line);
      if (y - plot.top >= 12) _text(canvas, text, Offset(plot.left + 2, y - 2), above: true);
    }
    for (final (x, text) in columns) {
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), line);
      _text(canvas, text, Offset(x.clamp(plot.left + 8, plot.right - 8), size.height - _pad.bottom / 2), center: true);
    }
  }

  /// A smooth curve through [pts] with a gradient along it and a glow, solid
  /// through [solidUpTo] and dashed after (what's still to come), and a
  /// gradient fill under the solid part unless [fill] is false.
  void series(
    Canvas canvas,
    List<Offset> pts,
    ChartSeries colors, {
    required int solidUpTo,
    double width = 2.4,
    bool fill = true,
  }) {
    if (pts.isEmpty) return;
    final shader = ui.Gradient.linear(Offset(plot.left, 0), Offset(plot.right, 0), [colors.start, colors.end]);
    final solidEnd = solidUpTo.clamp(-1, pts.length - 1);
    final solid = solidEnd >= 1 ? smoothPath(pts.sublist(0, solidEnd + 1)) : null;

    if (fill && solid != null) {
      final area = Path.from(solid)
        ..lineTo(pts[solidEnd].dx, plot.bottom)
        ..lineTo(pts.first.dx, plot.bottom)
        ..close();
      final top = pts.take(solidEnd + 1).map((p) => p.dy).reduce(math.min);
      canvas.drawPath(
        area,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, top),
            Offset(0, plot.bottom),
            [colors.end.withValues(alpha: _dark ? 0.38 : 0.22), colors.start.withValues(alpha: 0.02)],
          ),
      );
    }
    if (solid != null) {
      canvas.drawPath(
        solid,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 5
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6)
          ..color = Colors.white.withValues(alpha: _dark ? 0.5 : 0.35),
      );
      canvas.drawPath(
        solid,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    if (solidEnd < pts.length - 1) {
      final rest = smoothPath(pts.sublist(math.max(solidEnd, 0)));
      final dash = Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 0.8
        ..strokeCap = StrokeCap.round;
      for (final m in rest.computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 9) {
          canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), dash);
        }
      }
    }
  }

  /// A glowing ring, like the reference's markers.
  void marker(Canvas canvas, Offset at, Color color, {bool small = false}) {
    final r = small ? 4.5 : 6.5;
    canvas.drawCircle(
      at,
      r + 5,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(at, r, Paint()..color = _panelBottom);
    canvas.drawCircle(
      at,
      r,
      Paint()
        ..color = _dark ? Colors.white : color
        ..style = PaintingStyle.stroke
        ..strokeWidth = small ? 2 : 2.5,
    );
    canvas.drawCircle(at, r * 0.45, Paint()..color = color);
  }

  /// The line at a tapped point.
  void cursor(Canvas canvas, double x) => canvas.drawLine(
    Offset(x, plot.top),
    Offset(x, plot.bottom),
    Paint()
      ..color = (_dark ? Colors.white : const Color(0xFF212B45)).withValues(alpha: 0.3)
      ..strokeWidth = 1,
  );

  /// A smooth curve through the points that never swings past them
  /// (monotone cubic), so running totals still only go one way.
  static Path smoothPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    final n = pts.length;
    if (n < 3) {
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      return path;
    }
    final dx = [for (var i = 0; i < n - 1; i++) pts[i + 1].dx - pts[i].dx];
    final m = [for (var i = 0; i < n - 1; i++) dx[i] == 0 ? 0.0 : (pts[i + 1].dy - pts[i].dy) / dx[i]];
    final t = List<double>.filled(n, 0);
    t[0] = m.first;
    t[n - 1] = m.last;
    for (var i = 1; i < n - 1; i++) {
      t[i] = m[i - 1] * m[i] <= 0 ? 0 : (m[i - 1] + m[i]) / 2;
    }
    for (var i = 0; i < n - 1; i++) {
      if (m[i] == 0) {
        t[i] = 0;
        t[i + 1] = 0;
        continue;
      }
      final a = t[i] / m[i], b = t[i + 1] / m[i];
      final s = a * a + b * b;
      if (s > 9) {
        final k = 3 / math.sqrt(s);
        t[i] = k * a * m[i];
        t[i + 1] = k * b * m[i];
      }
    }
    for (var i = 0; i < n - 1; i++) {
      final h = dx[i] / 3;
      path.cubicTo(
        pts[i].dx + h,
        pts[i].dy + t[i] * h,
        pts[i + 1].dx - h,
        pts[i + 1].dy - t[i + 1] * h,
        pts[i + 1].dx,
        pts[i + 1].dy,
      );
    }
    return path;
  }

  /// A round grid step: 1, 2, 2.5 or 5 times a power of ten.
  static double niceStep(double v) {
    if (v <= 0) return 1;
    final p = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    for (final m in [1.0, 2.0, 2.5, 5.0, 10.0]) {
      if (v <= m * p) return m * p;
    }
    return 10 * p;
  }

  static void _text(Canvas canvas, String text, Offset at, {bool center = false, bool above = false}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: _labelStyle),
      textDirection: ui.TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center ? at.dx - tp.width / 2 : at.dx, above ? at.dy - tp.height : at.dy - tp.height / 2));
  }
}

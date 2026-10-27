import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../theme/app_theme.dart';
import '../services/holiday_service.dart';
import 'custom_button.dart';

/// The app's date picker: a clear month calendar with big month arrows and
/// buttons that read well in light and dark, and the country's public holidays
/// marked, with their names. Returns the chosen day (at midnight), or null.
Future<DateTime?> showNestiyDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => NestiyDatePicker(initialDate: initialDate, firstDate: firstDate, lastDate: lastDate),
  );
}

class NestiyDatePicker extends StatefulWidget {
  const NestiyDatePicker({super.key, required this.initialDate, required this.firstDate, required this.lastDate});

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<NestiyDatePicker> createState() => _NestiyDatePickerState();
}

class _NestiyDatePickerState extends State<NestiyDatePicker> {
  late DateTime _selected = _day(widget.initialDate);
  late DateTime _month = DateTime(_selected.year, _selected.month);
  final _holidays = Get.isRegistered<HolidayService>() ? Get.find<HolidayService>() : HolidayService();

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _loadHolidays();
  }

  // This month's year, and the next one in December (so January shows too).
  void _loadHolidays() {
    for (final y in {_month.year, if (_month.month == 12) _month.year + 1}) {
      if (_holidays.loaded(y).isEmpty) {
        _holidays.forYear(y).then((_) {
          if (mounted) setState(() {});
        });
      }
    }
  }

  Holiday? _holidayOn(DateTime d) => _holidays.loaded(d.year)[d];

  bool get _canGoBack => _month.isAfter(DateTime(widget.firstDate.year, widget.firstDate.month));
  bool get _canGoNext => _month.isBefore(DateTime(widget.lastDate.year, widget.lastDate.month));

  void _go(int months) {
    if (months < 0 && !_canGoBack || months > 0 && !_canGoNext) return;
    setState(() => _month = DateTime(_month.year, _month.month + months));
    _loadHolidays();
  }

  bool _inRange(DateTime d) => !d.isBefore(_day(widget.firstDate)) && !d.isAfter(_day(widget.lastDate));

  @override
  Widget build(BuildContext context) {
    final holiday = _holidayOn(_selected);
    final monthHolidays = _holidays.loaded(_month.year).values.where((h) => h.date.month == _month.month).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final today = _day(DateTime.now());

    return Dialog(
      backgroundColor: AppTheme.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select date',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.greyColor),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormat('EEE, d MMM yyyy').format(_selected),
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.textColor),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 160),
                child: holiday == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _HolidayChip(name: holiday.name),
                      ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _MonthArrow(
                    key: const ValueKey('previous-month'),
                    icon: Icons.chevron_left_rounded,
                    tooltip: 'Previous month',
                    onTap: _canGoBack ? () => _go(-1) : null,
                  ),
                  Expanded(
                    child: Text(
                      DateFormat('MMMM yyyy').format(_month),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textColor),
                    ),
                  ),
                  _MonthArrow(
                    key: const ValueKey('next-month'),
                    icon: Icons.chevron_right_rounded,
                    tooltip: 'Next month',
                    onTap: _canGoNext ? () => _go(1) : null,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onHorizontalDragEnd: (d) {
                  final v = d.primaryVelocity ?? 0;
                  if (v.abs() > 200) _go(v < 0 ? 1 : -1);
                },
                child: _MonthGrid(
                  month: _month,
                  selected: _selected,
                  today: today,
                  holidayOn: _holidayOn,
                  inRange: _inRange,
                  onTap: (d) => setState(() => _selected = d),
                ),
              ),
              if (monthHolidays.isNotEmpty) ...[
                const SizedBox(height: 10),
                for (final h in monthHolidays)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(color: AppTheme.dangerText, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 52,
                          child: Text(
                            DateFormat('d MMM').format(h.date),
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.dangerText),
                          ),
                        ),
                        Expanded(
                          child: Text(h.name, style: TextStyle(fontSize: 12.5, color: AppTheme.textColor)),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _inRange(today)
                        ? () => setState(() {
                            _selected = today;
                            _month = DateTime(today.year, today.month);
                            _loadHolidays();
                          })
                        : null,
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                      textStyle: const TextStyle(fontFamily: 'Manrope', fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    icon: const Icon(Icons.today_rounded, size: 18),
                    label: const Text('Today'),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 96,
                    child: CustomButton(
                      label: 'Cancel',
                      height: 44,
                      variant: ButtonVariant.secondary,
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 84,
                    child: CustomButton(
                      key: const ValueKey('date-ok'),
                      label: 'OK',
                      height: 44,
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      onPressed: () => Navigator.of(context).pop(_selected),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HolidayChip extends StatelessWidget {
  const _HolidayChip({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.dangerSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.dangerBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.celebration_rounded, size: 16, color: AppTheme.dangerText),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              name,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.dangerText),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({super.key, required this.icon, required this.tooltip, this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? AppTheme.primaryColor.withValues(alpha: 0.16) : AppTheme.greyTint2,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 28, color: enabled ? AppTheme.primaryColor : AppTheme.greyTint1),
          ),
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.today,
    required this.holidayOn,
    required this.inRange,
    required this.onTap,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Holiday? Function(DateTime) holidayOn;
  final bool Function(DateTime) inRange;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final loc = MaterialLocalizations.of(context);
    final firstDow = loc.firstDayOfWeekIndex; // 0 = Sunday
    final lead = (DateTime(month.year, month.month).weekday % 7 - firstDow) % 7;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final cells = ((lead + days) / 7).ceil() * 7;

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Text(
                  loc.narrowWeekdays[(firstDow + i) % 7],
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.greyColor),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var row = 0; row < cells ~/ 7; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _cell(row * 7 + col - lead + 1, days)),
            ],
          ),
      ],
    );
  }

  Widget _cell(int dayNumber, int days) {
    if (dayNumber < 1 || dayNumber > days) return const SizedBox(height: 44);
    final d = DateTime(month.year, month.month, dayNumber);
    final isSelected = d == selected;
    final isToday = d == today;
    final holiday = holidayOn(d);
    final enabled = inRange(d);
    final color = isSelected
        ? Colors.white
        : !enabled
        ? AppTheme.greyTint1
        : holiday != null
        ? AppTheme.dangerText
        : AppTheme.textColor;
    return Semantics(
      button: true,
      selected: isSelected,
      label: holiday == null ? null : '${DateFormat('d MMMM').format(d)}, ${holiday.name}',
      child: InkWell(
        key: ValueKey('day-$dayNumber'),
        borderRadius: BorderRadius.circular(22),
        onTap: enabled ? () => onTap(d) : null,
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryColor : null,
                shape: BoxShape.circle,
                border: isToday && !isSelected ? Border.all(color: AppTheme.primaryColor, width: 1.6) : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '$dayNumber',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isSelected || isToday || holiday != null ? FontWeight.w800 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                  if (holiday != null)
                    Positioned(
                      bottom: 4,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.white : AppTheme.dangerText,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

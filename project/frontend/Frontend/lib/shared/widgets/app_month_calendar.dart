import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_time_utils.dart';
import 'app_day_dot.dart';

/// Optional non-colour marker (icon + colour + accessible label) rendered on a
/// calendar day cell when data for that date is loaded.
class AppCalendarDayMarker {
  const AppCalendarDayMarker({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;
}

/// Monday-first month calendar of [AppDayDot]s with a soft connecting band
/// behind consecutive completed days (streak visual), optional week band
/// highlight, optional selected date ring, and optional per-day markers.
class AppMonthCalendar extends StatelessWidget {
  const AppMonthCalendar({
    super.key,
    required this.monthDate,
    required this.completedDates,
    this.todayIst,
    this.accentColor,
    this.highlightedWeekStart,
    this.selectedDate,
    this.dayMarkers,
    this.showFilledSemantics = true,
    this.onSelectDate,
  });

  final DateTime monthDate;
  final Set<DateTime> completedDates;

  /// Defaults to [AppDateTimeUtils.todayIstDate] when omitted.
  final DateTime? todayIst;

  final Color? accentColor;

  /// When provided, highlights the full Monday–Sunday week row containing this
  /// date with a soft connecting band.
  final DateTime? highlightedWeekStart;

  /// Optional selected date highlight (e.g. master-detail view).
  final DateTime? selectedDate;

  /// Optional per-day markers keyed by calendar date (year/month/day). Dates
  /// absent from this map render without a marker.
  final Map<String, AppCalendarDayMarker>? dayMarkers;

  /// Set to `false` when using [dayMarkers] instead of completed/unfilled
  /// semantics (e.g. Seva roster calendar).
  final bool showFilledSemantics;

  final ValueChanged<DateTime>? onSelectDate;

  static const List<String> _weekdayLabels = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  bool _isCompleted(DateTime d) => completedDates.any(
        (x) => x.year == d.year && x.month == d.month && x.day == d.day,
      );

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _inHighlightedWeek(DateTime d) {
    final start = highlightedWeekStart;
    if (start == null) return false;
    final normStart = AppDateTimeUtils.weekStartMonday(start);
    final normEnd = normStart.add(const Duration(days: 6));
    final normD = DateTime(d.year, d.month, d.day);
    return !normD.isBefore(normStart) && !normD.isAfter(normEnd);
  }

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(monthDate.year, monthDate.month, 1);
    final daysInMonth = DateTime(monthDate.year, monthDate.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - DateTime.monday;
    final totalCells = leadingBlanks + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    final today = todayIst ?? AppDateTimeUtils.todayIstDate();
    final fillAccent = accentColor ?? context.accentColors.green.foreground;
    final bandColor = fillAccent.withValues(alpha: 0.22);
    final weekBandColor = fillAccent.withValues(alpha: 0.14);
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final hasMarkers = dayMarkers != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (final label in _weekdayLabels)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (var row = 0; row < rowCount; row++)
          Builder(
            builder: (context) {
              final rowHasHighlightedWeek = highlightedWeekStart != null &&
                  List<bool>.generate(7, (col) {
                    final dayNum = row * 7 + col - leadingBlanks + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) return false;
                    return _inHighlightedWeek(
                      DateTime(monthDate.year, monthDate.month, dayNum),
                    );
                  }).any((v) => v);

              final rowWidget = Row(
                children: List<Widget>.generate(7, (col) {
                  final cellIndex = row * 7 + col;
                  final dayNum = cellIndex - leadingBlanks + 1;
                  if (dayNum < 1 || dayNum > daysInMonth) {
                    return Expanded(
                      child: SizedBox(height: hasMarkers ? 48 : 36),
                    );
                  }

                  final date = DateTime(monthDate.year, monthDate.month, dayNum);
                  final filled = _isCompleted(date);
                  final prevFilled = dayNum > 1 &&
                      col > 0 &&
                      _isCompleted(date.subtract(const Duration(days: 1)));
                  final nextFilled = dayNum < daysInMonth &&
                      col < 6 &&
                      _isCompleted(date.add(const Duration(days: 1)));
                  final marker = dayMarkers?[
                      AppDateTimeUtils.formatDateForApi(date)];
                  final isToday = _sameDay(date, today);
                  final isSelected =
                      selectedDate != null && _sameDay(date, selectedDate!);

                  final semanticParts = <String>[
                    AppDateTimeUtils.formatDayAndShortDate(date),
                    if (isToday) 'today',
                    if (isSelected) 'selected',
                    if (marker != null)
                      marker.label
                    else if (showFilledSemantics)
                      filled ? 'filled' : 'not filled',
                  ];

                  return Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (filled && (prevFilled || nextFilled))
                          Positioned.fill(
                            child: Row(
                              children: [
                                Expanded(
                                  child: ColoredBox(
                                    color: prevFilled
                                        ? bandColor
                                        : Colors.transparent,
                                    child: const SizedBox(height: 34),
                                  ),
                                ),
                                Expanded(
                                  child: ColoredBox(
                                    color: nextFilled
                                        ? bandColor
                                        : Colors.transparent,
                                    child: const SizedBox(height: 34),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        AppDayDot(
                          dayNumber: dayNum,
                          isCompleted: filled,
                          isToday: isToday,
                          isSelected: isSelected,
                          accentColor: fillAccent,
                          size: 32,
                          markerIcon: marker?.icon,
                          markerColor: marker?.color,
                          semanticLabel: semanticParts.join(', '),
                          onTap: onSelectDate != null
                              ? () => onSelectDate!(date)
                              : null,
                        ),
                      ],
                    ),
                  );
                }),
              );

              if (!rowHasHighlightedWeek) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: rowWidget,
                );
              }

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: weekBandColor,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: rowWidget,
                ),
              );
            },
          ),
      ],
    );
  }
}

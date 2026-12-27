import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_tokens.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_time_utils.dart';

/// Single day entry passed to [AppHeatmapGrid].
class AppHeatmapDay {
  const AppHeatmapDay({
    required this.date,
    required this.isFilled,
    this.score,
  });

  final DateTime date;
  final bool isFilled;

  /// Optional score — intensity is computed **relatively within the loaded
  /// range** because there is no single fixed maximum possible score.
  final double? score;
}

/// Compact rounded-square consistency grid ordered Monday–Sunday by column.
///
/// Accessibility:
/// - Every cell exposes a full `Semantics` label (date, status, score).
/// - Tapping a cell opens a clear tooltip showing date + score so colour is
///   never the only signal.
class AppHeatmapGrid extends StatelessWidget {
  const AppHeatmapGrid({
    super.key,
    required this.days,
    this.accentColor,
    this.weeksToShow = 12,
    this.cellSize = 14,
    this.gap = 4,
    this.onTapDay,
  });

  final List<AppHeatmapDay> days;
  final Color? accentColor;
  final int weeksToShow;
  final double cellSize;
  final double gap;
  final ValueChanged<AppHeatmapDay>? onTapDay;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final baseAccent = accentColor ?? context.accentColors.pink.foreground;
    final emptyColor = colorScheme.surfaceContainerHighest;

    // Relative scaling strictly within loaded filled scores (never hardcoded max).
    final filledScores = days
        .where((d) => d.isFilled && d.score != null)
        .map((d) => d.score!)
        .toList(growable: false);
    final maxScore = filledScores.isEmpty
        ? null
        : filledScores.reduce((a, b) => a > b ? a : b);
    final minScore = filledScores.isEmpty
        ? null
        : filledScores.reduce((a, b) => a < b ? a : b);

    final byKey = <String, AppHeatmapDay>{
      for (final d in days) AppDateTimeUtils.formatDateForApi(d.date): d,
    };

    final today = AppDateTimeUtils.todayIstDate();
    final currentWeekMonday = AppDateTimeUtils.weekStartMonday(today);
    final firstMonday = currentWeekMonday.subtract(
      Duration(days: (weeksToShow - 1) * 7),
    );

    Color cellColorFor(AppHeatmapDay? entry) {
      if (entry == null || !entry.isFilled) return emptyColor;
      if (entry.score == null ||
          maxScore == null ||
          minScore == null ||
          maxScore <= minScore) {
        return baseAccent.withValues(alpha: 0.78);
      }
      final ratio = ((entry.score! - minScore) / (maxScore - minScore)).clamp(0.0, 1.0);
      final alpha = 0.35 + (ratio * 0.65);
      return baseAccent.withValues(alpha: alpha);
    }

    const weekdayLabels = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              for (var r = 0; r < 7; r++)
                SizedBox(
                  height: cellSize + gap,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: Text(
                        weekdayLabels[r],
                        style: context.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (var w = 0; w < weeksToShow; w++)
            Padding(
              padding: EdgeInsets.only(right: w == weeksToShow - 1 ? 0 : gap),
              child: Column(
                children: [
                  for (var r = 0; r < 7; r++)
                    Builder(
                      builder: (context) {
                        final date = firstMonday.add(Duration(days: w * 7 + r));
                        final key = AppDateTimeUtils.formatDateForApi(date);
                        final entry = byKey[key] ??
                            AppHeatmapDay(date: date, isFilled: false);
                        final friendlyDate =
                            AppDateTimeUtils.formatDayAndShortDate(date);
                        final tooltipMsg = entry.isFilled
                            ? (entry.score != null
                                ? '$friendlyDate: ${entry.score!.toStringAsFixed(0)} pts'
                                : '$friendlyDate: Filled')
                            : '$friendlyDate: Not filled';

                        return Padding(
                          padding: EdgeInsets.only(bottom: r == 6 ? 0 : gap),
                          child: Semantics(
                            button: true,
                            label: tooltipMsg,
                            excludeSemantics: true,
                            child: Tooltip(
                              message: tooltipMsg,
                              triggerMode: TooltipTriggerMode.tap,
                              child: GestureDetector(
                                onTap: onTapDay != null
                                    ? () => onTapDay!(entry)
                                    : null,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: cellColorFor(entry),
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.xs),
                                  ),
                                  child: SizedBox(
                                    width: cellSize,
                                    height: cellSize,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/sadhana_repository.dart';
import '../domain/sadhana_models.dart';
import 'sadhana_controller.dart';

/// Main Sadhana tab showing score summary, Mon–Sun week switcher,
/// IST lock banner, 7-day selector, and selected day actions.
class SadhanaHomeScreen extends ConsumerWidget {
  const SadhanaHomeScreen({super.key});

  Future<void> _showAuditHistorySheet(
    BuildContext context,
    WidgetRef ref,
    SadhanaEntry entry,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _AuditHistorySheet(
        entryId: entry.id,
        entryDate: entry.entryDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sadhanaWeekControllerProvider);
    final controller = ref.read(sadhanaWeekControllerProvider.notifier);

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: ResponsiveConstrainedBox(
          maxWidth: AppBreakpoints.readableContentMaxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.summary != null) ...[
                _ScoreSummaryRow(summary: state.summary!),
                const SizedBox(height: AppSpacing.md),
              ] else if (state.isLoading && state.week == null) ...[
                const AppLoadingSkeleton(
                  height: 92,
                  borderRadius: AppRadius.lg,
                  semanticLabel: 'Loading score summary',
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _WeekSwitcherCard(
                weekStartDate: state.weekStartDate,
                locked: state.week?.locked ?? false,
                canGoNext: state.canGoNextWeek,
                onPrevious: controller.goPreviousWeek,
                onNext: controller.goNextWeek,
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading && state.week == null)
                const AppSkeletonList(
                  itemCount: 3,
                  itemHeight: 84,
                  semanticLabel: 'Loading Sadhana week',
                )
              else if (state.errorMessage != null && state.week == null)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else if (state.week != null) ...[
                _DaySelectorCard(
                  week: state.week!,
                  selectedDate: state.selectedDate,
                  onSelectDate: controller.selectDate,
                ),
                const SizedBox(height: AppSpacing.md),
                _SelectedDayCard(
                  date: state.selectedDate,
                  entry: state.selectedEntry,
                  weekLocked: state.week!.locked,
                  onOpenEntry: () {
                    final dateParam =
                        AppDateTimeUtils.formatDateForApi(state.selectedDate);
                    context.push(
                      '${AppRoutes.sadhanaEntryPath}?date=$dateParam',
                    );
                  },
                  onOpenAuditHistory: state.selectedEntry != null
                      ? () => _showAuditHistorySheet(
                            context,
                            ref,
                            state.selectedEntry!,
                          )
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSecondaryButton(
                  label: 'View Full History',
                  icon: Icons.history,
                  onPressed: () => context.push(AppRoutes.sadhanaHistoryPath),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ScoreSummaryRow extends StatelessWidget {
  const _ScoreSummaryRow({required this.summary});

  final SadhanaScoreSummary summary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = constraints.maxWidth < 360;
        final weekCard = _SummaryStatCard(
          label: 'Current Week Score',
          value: summary.currentWeekScore.toStringAsFixed(0),
          caption: 'Calculated by server',
          icon: Icons.insights_outlined,
        );
        final monthCard = _SummaryStatCard(
          label: 'Monthly Average',
          value: summary.currentMonthAverage.toStringAsFixed(1),
          caption: 'Excludes incomplete week',
          icon: Icons.calendar_month_outlined,
        );

        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              weekCard,
              const SizedBox(height: AppSpacing.sm),
              monthCard,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: weekCard),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: monthCard),
          ],
        );
      },
    );
  }
}

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    label,
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(value, style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(caption, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _WeekSwitcherCard extends StatelessWidget {
  const _WeekSwitcherCard({
    required this.weekStartDate,
    required this.locked,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime weekStartDate;
  final bool locked;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final deadlineUtc = AppDateTimeUtils.sadhanaLockDeadlineUtc(weekStartDate);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous week',
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        AppDateTimeUtils.formatWeekRange(weekStartDate),
                        style: textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Monday – Sunday',
                        style: textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: canGoNext ? 'Next week' : 'Cannot view future weeks',
                  onPressed: canGoNext ? onNext : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.center,
              children: [
                AppStatusChip(
                  label: locked
                      ? 'Locked Permanently'
                      : 'Open • ${AppDateTimeUtils.formatTimeRemaining(deadlineUtc)}',
                  tone: locked ? AppStatusTone.warning : AppStatusTone.success,
                  icon: locked ? Icons.lock_outline : Icons.lock_open_outlined,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            DecoratedBox(
              decoration: BoxDecoration(
                color: locked
                    ? semanticColors.warningContainer
                    : colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Text(
                  locked
                      ? 'Read-only: This week locked permanently after ${AppDateTimeUtils.formatDeadlineIst(deadlineUtc)}. Scores cannot be edited.'
                      : 'Corrections stay open until ${AppDateTimeUtils.formatDeadlineIst(deadlineUtc)}.',
                  style: textTheme.bodySmall?.copyWith(
                    color: locked
                        ? semanticColors.onWarningContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DaySelectorCard extends StatelessWidget {
  const _DaySelectorCard({
    required this.week,
    required this.selectedDate,
    required this.onSelectDate,
  });

  final SadhanaWeek week;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;

  static const List<String> _dayLabels = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final textTheme = context.textTheme;
    final todayIst = AppDateTimeUtils.todayIstDate();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select Day', style: textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (var i = 0; i < 7; i++)
                  Builder(
                    builder: (context) {
                      final day = week.weekStartDate.add(Duration(days: i));
                      final isSelected = day.year == selectedDate.year &&
                          day.month == selectedDate.month &&
                          day.day == selectedDate.day;
                      final entry = week.entryForDate(day);
                      final isFuture = day.isAfter(todayIst);
                      final isFilled = entry != null;

                      final statusText = isFilled
                          ? 'Filled'
                          : isFuture
                              ? 'Upcoming'
                              : 'Missing';

                      return Semantics(
                        button: true,
                        selected: isSelected,
                        label:
                            '${_dayLabels[i]} ${day.day}, $statusText',
                        child: ChoiceChip(
                          selected: isSelected,
                          onSelected:
                              isFuture ? null : (_) => onSelectDate(day),
                          avatar: Icon(
                            isFilled
                                ? Icons.check_circle
                                : (week.locked
                                    ? Icons.lock_outline
                                    : Icons.radio_button_unchecked),
                            size: 16,
                            color: isFilled
                                ? semanticColors.success
                                : colorScheme.onSurfaceVariant,
                          ),
                          label: Text('${_dayLabels[i]} ${day.day}'),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({
    required this.date,
    required this.entry,
    required this.weekLocked,
    required this.onOpenEntry,
    this.onOpenAuditHistory,
  });

  final DateTime date;
  final SadhanaEntry? entry;
  final bool weekLocked;
  final VoidCallback onOpenEntry;
  final VoidCallback? onOpenAuditHistory;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final hasEntry = entry != null;

    final statusChip = hasEntry
        ? AppStatusChip(
            label: weekLocked ? 'Submitted • Locked' : 'Submitted',
            tone: weekLocked ? AppStatusTone.warning : AppStatusTone.success,
            icon: weekLocked ? Icons.lock_outline : Icons.check_circle_outline,
          )
        : AppStatusChip(
            label: weekLocked ? 'Not Filled • Locked' : 'Not Filled Yet',
            tone: weekLocked ? AppStatusTone.neutral : AppStatusTone.info,
            icon: weekLocked ? Icons.lock_outline : Icons.edit_calendar_outlined,
          );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  AppDateTimeUtils.formatDayAndShortDate(date),
                  style: textTheme.titleLarge,
                ),
                statusChip,
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (hasEntry) ...[
              Text(
                'Daily Score (server-calculated): '
                '${entry!.calculatedScore.toStringAsFixed(0)}',
                style: textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Submitted: ${AppDateTimeUtils.formatDateTimeIst(entry!.createdAt)}',
                style: textTheme.bodySmall,
              ),
              if (entry!.remarks != null && entry!.remarks!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  entry!.remarks!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Detailed activity-wise breakdown is deferred per SRS 9.9.',
                style: textTheme.bodySmall,
              ),
            ] else ...[
              Text(
                weekLocked
                    ? 'No entry was recorded for this day before the lock deadline. Late entries receive 0 card-filling marks but count toward consistency.'
                    : 'Fill your daily Sadhana Card. Same-day and next-day submissions earn 5 card-filling marks.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppPrimaryButton(
              label: hasEntry
                  ? (weekLocked ? 'View Locked Entry' : 'Edit Entry')
                  : (weekLocked ? 'Add Late Entry' : 'Fill Sadhana Card'),
              icon: hasEntry
                  ? (weekLocked ? Icons.visibility_outlined : Icons.edit_outlined)
                  : Icons.add_task_outlined,
              onPressed: onOpenEntry,
            ),
            if (hasEntry && onOpenAuditHistory != null) ...[
              const SizedBox(height: AppSpacing.xs),
              AppSecondaryButton(
                label: 'Correction History',
                icon: Icons.history_outlined,
                onPressed: onOpenAuditHistory,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AuditHistorySheet extends ConsumerWidget {
  const _AuditHistorySheet({
    required this.entryId,
    required this.entryDate,
  });

  final String entryId;
  final DateTime entryDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: FutureBuilder<SadhanaResult<List<SadhanaAuditItem>>>(
          future: ref
              .read(sadhanaRepositoryProvider)
              .fetchEntryAuditHistory(entryId),
          builder: (context, snapshot) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Correction History • ${AppDateTimeUtils.formatDateShort(entryDate)}',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Read-only audit log (proposed API endpoint).',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (!snapshot.hasData)
                    const AppSkeletonList(itemCount: 2, itemHeight: 64)
                  else
                    switch (snapshot.data!) {
                      SadhanaError(:final failure) => AppErrorState(
                          message: failure.message,
                          isOffline: failure.isOffline,
                        ),
                      SadhanaSuccess(:final value) => value.isEmpty
                          ? const AppEmptyState(
                              icon: Icons.history_outlined,
                              title: 'No history yet',
                              message:
                                  'Changes to this entry will appear here.',
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: value.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.xs),
                              itemBuilder: (context, index) {
                                final item = value[index];
                                return Card(
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.all(AppSpacing.sm),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.action,
                                          style: textTheme.titleSmall,
                                        ),
                                        const SizedBox(height: AppSpacing.xxs),
                                        Text(
                                          '${item.actorName} • ${AppDateTimeUtils.formatDateTimeIst(item.timestamp)}',
                                          style: textTheme.bodySmall,
                                        ),
                                        if (item.newValue != null) ...[
                                          const SizedBox(height: AppSpacing.xxs),
                                          Text(
                                            item.previousValue != null
                                                ? '${item.previousValue} → ${item.newValue}'
                                                : item.newValue!,
                                            style: textTheme.bodyMedium
                                                ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                        if (item.reason != null &&
                                            item.reason!.isNotEmpty) ...[
                                          const SizedBox(height: AppSpacing.xxs),
                                          Text(
                                            'Reason: ${item.reason}',
                                            style: textTheme.bodySmall,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    },
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

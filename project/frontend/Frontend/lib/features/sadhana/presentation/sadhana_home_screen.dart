import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/server_clock.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/sadhana_repository.dart';
import '../domain/sadhana_models.dart';
import 'sadhana_controller.dart';

/// Main Sadhana tab styled with dark-first bento cards, hero week summary,
/// Monday-first [AppWeekStrip], server-calculated streak stats, IST lock
/// banner, and selected day actions.
///
/// NOTE: Never computes a consistency percentage client-side; displays
/// `"N of 7 days filled"` from loaded `SadhanaWeek.entries` only.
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
    final serverClock = ref.watch(serverClockProvider);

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
              if (state.isLoading && state.week == null) ...[
                const AppLoadingSkeleton(
                  height: 220,
                  borderRadius: AppRadius.card,
                  semanticLabel: 'Loading Sadhana week',
                ),
                const SizedBox(height: AppSpacing.bentoGap),
                const AppSkeletonList(
                  itemCount: 2,
                  itemHeight: 112,
                  semanticLabel: 'Loading Sadhana details',
                ),
              ] else if (state.errorMessage != null && state.week == null)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else if (state.week != null) ...[
                _HeroWeekCard(
                  week: state.week!,
                  selectedDate: state.selectedDate,
                  canGoNext: state.canGoNextWeekFrom(serverClock.nowUtc()),
                  nowUtc: serverClock.nowUtc(),
                  onPrevious: controller.goPreviousWeek,
                  onNext: controller.goNextWeek,
                  onSelectDate: controller.selectDate,
                ),
                if (state.week!.categorySummaries.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.bentoGap),
                  _CategorySummariesCard(week: state.week!),
                ],
                if (state.summary != null) ...[
                  const SizedBox(height: AppSpacing.bentoGap),
                  _ScoreBentoGrid(
                    summary: state.summary!,
                    finalWeeklyPercentage: state.week!.finalWeeklyPercentage,
                  ),
                ],
                const SizedBox(height: AppSpacing.bentoGap),
                _StreakStatsRow(stats: state.stats),
                const SizedBox(height: AppSpacing.bentoGap),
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
                  onOpenAuditHistory:
                      FeatureFlags.sadhanaAuditHistory &&
                              state.selectedEntry != null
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

class _HeroWeekCard extends StatelessWidget {
  const _HeroWeekCard({
    required this.week,
    required this.selectedDate,
    required this.canGoNext,
    required this.nowUtc,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectDate,
  });

  final SadhanaWeek week;
  final DateTime selectedDate;
  final bool canGoNext;
  final DateTime nowUtc;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;
    final accents = context.accentColors;
    final todayIst = AppDateTimeUtils.todayIstDate();
    final deadlineUtc =
        AppDateTimeUtils.sadhanaLockDeadlineUtc(week.weekStartDate);
    final filledCount = week.entries.length.clamp(0, 7);
    final completedDates = week.entries.map((e) => e.entryDate).toSet();

    return AppBentoCard(
      accent: week.locked ? null : accents.blue,
      radius: AppRadius.cardLg,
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
                      AppDateTimeUtils.formatWeekRange(week.weekStartDate),
                      style: textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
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
          const SizedBox(height: AppSpacing.md),
          AppStreakHero(
            value: filledCount,
            label: 'days filled this week',
            caption: '$filledCount of 7 days filled',
            icon: week.locked
                ? Icons.lock_outline_rounded
                : Icons.self_improvement_rounded,
            accent: week.locked ? accents.yellow : accents.blue,
          ),
          const SizedBox(height: AppSpacing.md),
          AppProgressBar(
            progress: filledCount / 7,
            color: week.locked
                ? semanticColors.warning
                : accents.blue.foreground,
            semanticLabel: '$filledCount of 7 days filled this week',
          ),
          const SizedBox(height: AppSpacing.md),
          AppWeekStrip(
            weekStartDate: week.weekStartDate,
            completedDates: completedDates,
            todayIst: todayIst,
            accentColor: accents.green.foreground,
            onSelectDate: (day) {
              if (!day.isAfter(todayIst)) {
                onSelectDate(day);
              }
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.center,
            children: [
              AppStatusChip(
                label: week.locked
                    ? 'Locked Permanently'
                    : 'Open • ${AppDateTimeUtils.formatTimeRemaining(deadlineUtc, nowUtc: nowUtc)}',
                tone: week.locked
                    ? AppStatusTone.warning
                    : AppStatusTone.success,
                icon: week.locked
                    ? Icons.lock_outline
                    : Icons.lock_open_outlined,
              ),
              if (filledCount == 7)
                AppBadge(
                  label: 'All 7 filled',
                  icon: Icons.check_rounded,
                  accent: accents.green,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          DecoratedBox(
            decoration: BoxDecoration(
              color: week.locked
                  ? semanticColors.warningContainer
                  : colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: week.locked
                    ? semanticColors.warning.withValues(alpha: 0.35)
                    : colorScheme.outlineVariant,
                width: AppBorder.hairline,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Text(
                week.locked
                    ? 'Read-only: This week locked permanently after ${AppDateTimeUtils.formatDeadlineIst(deadlineUtc)}. Scores cannot be edited.'
                    : 'Corrections stay open until ${AppDateTimeUtils.formatDeadlineIst(deadlineUtc)}.',
                style: textTheme.bodySmall?.copyWith(
                  color: week.locked
                      ? semanticColors.onWarningContainer
                      : colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySummariesCard extends StatelessWidget {
  const _CategorySummariesCard({required this.week});

  final SadhanaWeek week;

  @override
  Widget build(BuildContext context) {
    final accents = context.accentColors;
    final textTheme = context.textTheme;
    final finalPct = week.finalWeeklyPercentage;

    return AppBentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: [
              Text('Weekly Category Breakdown', style: textTheme.titleMedium),
              Text(
                finalPct != null
                    ? '${finalPct.toStringAsFixed(2)}%'
                    : '—',
                style: textTheme.titleMedium?.copyWith(
                  color: accents.blue.foreground,
                ),
              ),
            ],
          ),
          if (week.configVersion != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Scoring config ${week.configVersion} (server-calculated)',
              style: textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          for (final item in week.categorySummaries) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.category.label,
                    style: textTheme.bodyMedium,
                  ),
                ),
                Text(
                  '${item.percentage.toStringAsFixed(2)}%',
                  style: textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            AppProgressBar(
              progress: (item.percentage / 100).clamp(0.0, 1.0),
              color: switch (item.category) {
                SadhanaCategory.body => accents.orange.foreground,
                SadhanaCategory.soul => accents.purple.foreground,
                SadhanaCategory.studiesAndCleanliness =>
                  accents.green.foreground,
              },
              semanticLabel:
                  '${item.category.label}: ${item.percentage.toStringAsFixed(2)} percent',
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _ScoreBentoGrid extends StatelessWidget {
  const _ScoreBentoGrid({
    required this.summary,
    this.finalWeeklyPercentage,
  });

  final SadhanaScoreSummary summary;
  final double? finalWeeklyPercentage;

  @override
  Widget build(BuildContext context) {
    final accents = context.accentColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = constraints.maxWidth < 300;
        final weekTile = AppStatTile(
          label: 'Current Week Score',
          value: finalWeeklyPercentage != null
              ? '${finalWeeklyPercentage!.toStringAsFixed(2)}%'
              : summary.currentWeekScore.toStringAsFixed(0),
          subtitle: finalWeeklyPercentage != null
              ? 'Server score ${summary.currentWeekScore.toStringAsFixed(0)}'
              : 'Calculated by server',
          icon: Icons.insights_outlined,
          accent: accents.orange,
        );
        final monthTile = AppStatTile(
          label: 'Monthly Average',
          value: summary.currentMonthAverage.toStringAsFixed(1),
          subtitle: 'Excludes incomplete week',
          icon: Icons.calendar_month_outlined,
          accent: accents.purple,
        );

        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              weekTile,
              const SizedBox(height: AppSpacing.bentoGap),
              monthTile,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: weekTile),
            const SizedBox(width: AppSpacing.bentoGap),
            Expanded(child: monthTile),
          ],
        );
      },
    );
  }
}

/// Displays server-calculated streak metrics from `GET /sadhana/me/stats`.
/// Falls back to `'—'` only when stats are unavailable.
class _StreakStatsRow extends StatelessWidget {
  const _StreakStatsRow({this.stats});

  final SadhanaStats? stats;

  @override
  Widget build(BuildContext context) {
    final accents = context.accentColors;
    final current = stats;
    final streakSubtitle = current != null
        ? '${current.daysFilledInMonth}/${current.eligibleDaysInMonth} days • '
            '${current.monthlyConsistencyPercent.toStringAsFixed(2)}%'
        : 'Server stats unavailable';

    return LayoutBuilder(
      builder: (context, constraints) {
        final stack = constraints.maxWidth < 300;
        final streakTile = AppStatTile(
          label: 'Streak Days',
          value: current != null ? '${current.currentStreakDays}' : '—',
          subtitle: streakSubtitle,
          icon: Icons.local_fire_department_outlined,
          accent: accents.pink,
        );
        final bestTile = AppStatTile(
          label: 'Best Streak',
          value: current != null ? '${current.bestStreakDays}' : '—',
          subtitle: current != null
              ? '${current.totalDaysFilled} total days filled'
              : 'Server stats unavailable',
          icon: Icons.workspace_premium_outlined,
          accent: accents.yellow,
        );

        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              streakTile,
              const SizedBox(height: AppSpacing.bentoGap),
              bestTile,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: streakTile),
            const SizedBox(width: AppSpacing.bentoGap),
            Expanded(child: bestTile),
          ],
        );
      },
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
    final accents = context.accentColors;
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
            icon: weekLocked
                ? Icons.lock_outline
                : Icons.edit_calendar_outlined,
          );

    return AppBentoCard(
      accent: hasEntry && !weekLocked ? accents.green : null,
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
                color: weekLocked
                    ? colorScheme.onSurface
                    : accents.green.foreground,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: [
                Text(
                  'Card-filling marks: ${entry!.cardFillingMarks.toStringAsFixed(0)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (entry!.late)
                  const AppStatusChip(
                    label: 'Late',
                    tone: AppStatusTone.warning,
                    icon: Icons.schedule_outlined,
                  ),
              ],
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
                                return AppBentoCard(
                                  radius: AppRadius.cardSm,
                                  padding: const EdgeInsets.all(AppSpacing.sm),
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
                                          style: textTheme.bodyMedium?.copyWith(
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

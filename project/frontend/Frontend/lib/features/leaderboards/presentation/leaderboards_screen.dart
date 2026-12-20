import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/mock_leaderboard_repository.dart';
import '../domain/leaderboard_models.dart';
import 'leaderboard_controller.dart';

/// Weekly and monthly group & combined leaderboards.
///
/// Enforces:
/// - Competition ranking (`1, 2, 2, 4, 5`) with ties crossing rank 5 included.
/// - **SRS 10.5:** Devotees see Top 5 only; Preachers can toggle Full Rankings.
/// - **SRS 6:** Displays only `rank`, `devoteeName`, `uniqueId`, `groupName`, `score`.
/// - `TODO`: Percentage / Consistency toggle awaits `metricType` in `openapi.yaml`.
class LeaderboardsScreen extends ConsumerWidget {
  const LeaderboardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(leaderboardControllerProvider);
    final controller = ref.read(leaderboardControllerProvider.notifier);
    final user = ref.watch(currentUserProvider);
    final isPreacher = user?.isPreacher ?? false;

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
              if (state.mySummary != null) ...[
                _MyRankingsCard(summary: state.mySummary!),
                const SizedBox(height: AppSpacing.md),
              ],
              _LeaderboardFiltersCard(
                state: state,
                isPreacher: isPreacher,
                onScopeChanged: controller.setScope,
                onPeriodChanged: controller.setPeriod,
                onGroupChanged: controller.setGroup,
                onPreviousPeriod: controller.goPreviousPeriod,
                onNextPeriod: controller.goNextPeriod,
                onToggleFull: controller.toggleFullRankings,
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading && state.entries.isEmpty)
                const AppSkeletonList(
                  itemCount: 5,
                  itemHeight: 72,
                  semanticLabel: 'Loading leaderboard rankings',
                )
              else if (state.errorMessage != null && state.entries.isEmpty)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else if (state.entries.isEmpty)
                const AppEmptyState(
                  icon: Icons.leaderboard_outlined,
                  title: 'No locked rankings yet',
                  message:
                      'Rankings update automatically after weekly scores permanently lock on Monday, 11:59 PM IST.',
                )
              else ...[
                _RankingHeaderNote(
                  periodLabel: state.board?.periodLabel ?? '',
                  isMonthly: state.period == LeaderboardPeriod.monthly,
                  isFullView: state.showFullRankings && isPreacher,
                  entryCount: state.entries.length,
                ),
                const SizedBox(height: AppSpacing.sm),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.entries.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final entry = state.entries[index];
                    final isMe = user != null && entry.uniqueId == user.uniqueId;
                    return _LeaderboardRowCard(
                      entry: entry,
                      isCurrentUser: isMe,
                    );
                  },
                ),
                if (state.showFullRankings &&
                    isPreacher &&
                    state.hasNextPage) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppSecondaryButton(
                    label: 'Load More Rankings',
                    icon: Icons.expand_more,
                    isLoading: state.isLoadingMore,
                    onPressed: controller.loadMore,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  isPreacher
                      ? 'Competition ranking (1, 2, 2, 4). Scores update after Monday 11:59 PM IST lock.'
                      : 'Showing Top 5 (including ties at rank 5). Full rankings are available to preachers only (SRS 10.5).',
                  style: context.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'TODO: Percentage / Consistency switcher awaits metricType in openapi.yaml.',
                  style: context.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MyRankingsCard extends StatelessWidget {
  const _MyRankingsCard({required this.summary});

  final MyLeaderboardSummary summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Rankings', style: context.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                _MyRankPill(
                  label: 'Weekly Group',
                  entry: summary.weeklyGroupRank,
                ),
                _MyRankPill(
                  label: 'Weekly Combined',
                  entry: summary.weeklyCombinedRank,
                ),
                _MyRankPill(
                  label: 'Monthly Group',
                  entry: summary.monthlyGroupRank,
                ),
                _MyRankPill(
                  label: 'Monthly Combined',
                  entry: summary.monthlyCombinedRank,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MyRankPill extends StatelessWidget {
  const _MyRankPill({
    required this.label,
    required this.entry,
  });

  final String label;
  final LeaderboardEntry? entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: textTheme.labelSmall),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              entry != null
                  ? '#${entry!.rank} • ${entry!.score.toStringAsFixed(1)}'
                  : '—',
              style: textTheme.titleSmall?.copyWith(color: colorScheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardFiltersCard extends StatelessWidget {
  const _LeaderboardFiltersCard({
    required this.state,
    required this.isPreacher,
    required this.onScopeChanged,
    required this.onPeriodChanged,
    required this.onGroupChanged,
    required this.onPreviousPeriod,
    required this.onNextPeriod,
    required this.onToggleFull,
  });

  final LeaderboardState state;
  final bool isPreacher;
  final ValueChanged<LeaderboardScope> onScopeChanged;
  final ValueChanged<LeaderboardPeriod> onPeriodChanged;
  final ValueChanged<String> onGroupChanged;
  final VoidCallback onPreviousPeriod;
  final VoidCallback onNextPeriod;
  final ValueChanged<bool> onToggleFull;

  @override
  Widget build(BuildContext context) {
    final periodTitle = state.period == LeaderboardPeriod.weekly
        ? AppDateTimeUtils.formatWeekRange(state.weekStartDate)
        : AppDateTimeUtils.formatMonthFriendly(state.monthDate);
    final canGoNext = state.period == LeaderboardPeriod.weekly
        ? state.canGoNextWeek
        : state.canGoNextMonth;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final scope in LeaderboardScope.values)
                  ChoiceChip(
                    label: Text(scope.label),
                    selected: state.scope == scope,
                    onSelected: (_) => onScopeChanged(scope),
                  ),
                for (final period in LeaderboardPeriod.values)
                  ChoiceChip(
                    label: Text(period.label),
                    selected: state.period == period,
                    onSelected: (_) => onPeriodChanged(period),
                  ),
              ],
            ),
            if (isPreacher && state.scope == LeaderboardScope.group) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final group in MockLeaderboardRepository.groups)
                    FilterChip(
                      label: Text(group.name),
                      selected: state.selectedGroupId == group.id,
                      onSelected: (_) => onGroupChanged(group.id),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous ${state.period.label.toLowerCase()}',
                  onPressed: onPreviousPeriod,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    periodTitle,
                    style: context.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  tooltip: canGoNext
                      ? 'Next ${state.period.label.toLowerCase()}'
                      : 'Latest locked period',
                  onPressed: canGoNext ? onNextPeriod : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            if (isPreacher) ...[
              const SizedBox(height: AppSpacing.xs),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Show Full Rankings',
                  style: context.textTheme.bodyMedium,
                ),
                subtitle: Text(
                  'Preacher monitoring scope (off shows Top 5 + ties)',
                  style: context.textTheme.bodySmall,
                ),
                value: state.showFullRankings,
                onChanged: onToggleFull,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RankingHeaderNote extends StatelessWidget {
  const _RankingHeaderNote({
    required this.periodLabel,
    required this.isMonthly,
    required this.isFullView,
    required this.entryCount,
  });

  final String periodLabel;
  final bool isMonthly;
  final bool isFullView;
  final int entryCount;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        AppStatusChip(
          label: isFullView ? 'Full Scope ($entryCount)' : 'Top 5 & Ties',
          tone: AppStatusTone.info,
          icon: Icons.emoji_events_outlined,
        ),
        Text(
          isMonthly
              ? '$periodLabel • Locked weekly avg'
              : periodLabel,
          style: context.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _LeaderboardRowCard extends StatelessWidget {
  const _LeaderboardRowCard({
    required this.entry,
    required this.isCurrentUser,
  });

  final LeaderboardEntry entry;
  final bool isCurrentUser;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;

    final isTopThree = entry.rank <= 3;

    return Semantics(
      label:
          'Rank ${entry.rank}, ${entry.devoteeName}, ${entry.uniqueId}, ${entry.groupName}, score ${entry.score.toStringAsFixed(1)}',
      child: ExcludeSemantics(
        child: Card(
          color: isCurrentUser
              ? colorScheme.primaryContainer
              : colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: isTopThree
                        ? semanticColors.warningContainer
                        : semanticColors.neutralContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(
                      '#${entry.rank}',
                      style: textTheme.titleSmall?.copyWith(
                        color: isTopThree
                            ? semanticColors.onWarningContainer
                            : semanticColors.onNeutralContainer,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCurrentUser
                            ? '${entry.devoteeName} (You)'
                            : entry.devoteeName,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${entry.uniqueId} • ${entry.groupName}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  entry.score.toStringAsFixed(1),
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

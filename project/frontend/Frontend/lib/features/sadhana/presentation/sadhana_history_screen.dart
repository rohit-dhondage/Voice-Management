import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/sadhana_models.dart';
import 'sadhana_controller.dart';

/// Paginated historical Sadhana entries screen styled with dark-first bento
/// cards, Monday-first [AppMonthCalendar], relative-intensity [AppHeatmapGrid],
/// accessible [AppLineChart], and server-calculated streak stats.
class SadhanaHistoryScreen extends ConsumerStatefulWidget {
  const SadhanaHistoryScreen({super.key});

  @override
  ConsumerState<SadhanaHistoryScreen> createState() =>
      _SadhanaHistoryScreenState();
}

class _SadhanaHistoryScreenState extends ConsumerState<SadhanaHistoryScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      ref.read(sadhanaHistoryControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sadhanaHistoryControllerProvider);
    final controller = ref.read(sadhanaHistoryControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Sadhana History')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.loadInitial,
          child: state.isLoading && state.entries.isEmpty
              ? const SingleChildScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: ResponsiveConstrainedBox(
                    child: AppSkeletonList(
                      itemCount: 6,
                      itemHeight: 80,
                      semanticLabel: 'Loading Sadhana history',
                    ),
                  ),
                )
              : state.errorMessage != null && state.entries.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: AppErrorState(
                        message: state.errorMessage!,
                        isOffline: state.isOffline,
                        onRetry: controller.loadInitial,
                      ),
                    )
                  : state.entries.isEmpty
                      ? const SingleChildScrollView(
                          physics: AlwaysScrollableScrollPhysics(),
                          child: AppEmptyState(
                            icon: Icons.history_outlined,
                            title: 'No Sadhana history yet',
                            message:
                                'Your submitted daily Sadhana cards will appear here permanently.',
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          // index 0 = stats/calendar/heatmap/chart header
                          itemCount: state.entries.length + 2,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return ResponsiveConstrainedBox(
                                maxWidth: AppBreakpoints.readableContentMaxWidth,
                                child: _HistoryInsightsHeader(
                                  entries: state.entries,
                                  stats: state.stats,
                                  hasMore: state.hasNextPage,
                                ),
                              );
                            }

                            final entryIndex = index - 1;
                            if (entryIndex == state.entries.length) {
                              return ResponsiveConstrainedBox(
                                maxWidth: AppBreakpoints.readableContentMaxWidth,
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Center(
                                    child: state.isLoadingMore
                                        ? const CircularProgressIndicator()
                                        : Text(
                                            state.hasNextPage
                                                ? 'Scroll for more entries'
                                                : 'End of history',
                                            style: context.textTheme.bodySmall,
                                          ),
                                  ),
                                ),
                              );
                            }

                            final entry = state.entries[entryIndex];
                            return ResponsiveConstrainedBox(
                              maxWidth: AppBreakpoints.readableContentMaxWidth,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: _HistoryEntryCard(entry: entry),
                              ),
                            );
                          },
                        ),
        ),
      ),
    );
  }
}

class _HistoryInsightsHeader extends StatelessWidget {
  const _HistoryInsightsHeader({
    required this.entries,
    this.stats,
    required this.hasMore,
  });

  final List<SadhanaEntry> entries;
  final SadhanaStats? stats;
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    final accents = context.accentColors;
    final textTheme = context.textTheme;
    final todayIst = AppDateTimeUtils.todayIstDate();
    final completedDates = entries.map((e) => e.entryDate).toSet();

    final heatmapDays = entries
        .map(
          (e) => AppHeatmapDay(
            date: e.entryDate,
            isFilled: true,
            score: e.calculatedScore,
          ),
        )
        .toList(growable: false);

    final chronological = [...entries]
      ..sort((a, b) => a.entryDate.compareTo(b.entryDate));
    final chartPoints = chronological
        .map(
          (e) => AppChartPoint(
            label: AppDateTimeUtils.formatDateShort(e.entryDate),
            value: e.calculatedScore,
          ),
        )
        .toList(growable: false);

    String chartSummary() {
      if (chartPoints.isEmpty) {
        return 'No loaded entries available for score trend.';
      }
      final scores = chartPoints.map((p) => p.value).toList(growable: false);
      final minScore = scores.reduce((a, b) => a < b ? a : b);
      final maxScore = scores.reduce((a, b) => a > b ? a : b);
      return 'Score trend for ${chartPoints.length} loaded entries: '
          'ranging from ${minScore.toStringAsFixed(0)} to '
          '${maxScore.toStringAsFixed(0)} (server-calculated).';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final stack = constraints.maxWidth < 300;
              final loadedTile = AppStatTile(
                label: 'Loaded Entries',
                value: '${entries.length}',
                subtitle: hasMore ? 'Scroll to load more' : 'All loaded',
                icon: Icons.check_circle_outline,
                accent: accents.green,
              );
              final current = stats;
              final bestTile = AppStatTile(
                label: 'Best Streak',
                value: current != null ? '${current.bestStreakDays}' : '—',
                subtitle: current != null
                    ? 'Current: ${current.currentStreakDays} days'
                    : 'Server stats unavailable',
                icon: Icons.workspace_premium_outlined,
                accent: accents.yellow,
              );
              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    loadedTile,
                    const SizedBox(height: AppSpacing.bentoGap),
                    bestTile,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: loadedTile),
                  const SizedBox(width: AppSpacing.bentoGap),
                  Expanded(child: bestTile),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.bentoGap),
          AppBentoCard(
            accent: accents.green,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppDateTimeUtils.formatMonthFriendly(todayIst),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Filled days within loaded entries (IST).',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                AppMonthCalendar(
                  monthDate: todayIst,
                  completedDates: completedDates,
                  todayIst: todayIst,
                  accentColor: accents.green.foreground,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.bentoGap),
          AppBentoCard(
            accent: accents.pink,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Activity Heatmap', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Relative intensity across loaded entries. Tap any square for date and score.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                AppHeatmapGrid(
                  days: heatmapDays,
                  weeksToShow: 10,
                  accentColor: accents.pink.foreground,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.bentoGap),
          AppBentoCard(
            accent: accents.purple,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Score Trend', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                AppLineChart(
                  points: chartPoints,
                  summaryText: chartSummary(),
                  accentColor: accents.purple.foreground,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Records', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Locked weeks are permanently read-only after Monday, 11:59 PM IST.',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _HistoryEntryCard extends StatelessWidget {
  const _HistoryEntryCard({required this.entry});

  final SadhanaEntry entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final accents = context.accentColors;
    return AppBentoCard(
      radius: AppRadius.cardSm,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppDateTimeUtils.formatDayAndShortDate(entry.entryDate),
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Score: ${entry.calculatedScore.toStringAsFixed(0)}',
                  style: textTheme.bodyMedium?.copyWith(
                    color: entry.locked
                        ? context.colorScheme.onSurface
                        : accents.green.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Submitted ${AppDateTimeUtils.formatDateTimeIst(entry.createdAt)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          AppStatusChip(
            label: entry.locked ? 'Locked' : 'Open',
            tone: entry.locked ? AppStatusTone.warning : AppStatusTone.success,
            icon: entry.locked ? Icons.lock_outline : Icons.lock_open_outlined,
          ),
        ],
      ),
    );
  }
}

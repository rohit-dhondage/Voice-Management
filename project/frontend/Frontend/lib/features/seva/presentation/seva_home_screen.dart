import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/server_clock.dart';
import '../../../shared/models/decision_request.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/seva_models.dart';
import 'seva_controller.dart';
import 'seva_day_detail_screen.dart';
import 'seva_ui_helpers.dart';

/// Devotee Seva v2 screen (`openapi.yaml` v0.4.0):
/// - `My Sevas`: 3-line cards with 9-value merged status & tap-to-detail.
/// - `Catalogue`: server-returned `capacityPerDay`, `frequencyLimit`, `offeringWindow`.
/// - `Roster`: Monday-first month calendar reading `WeeklySevaRosterData.cells`
///   and server-authoritative `vacantCount` (side-by-side on wide screens).
/// - All `x-proposed` UI stays strictly behind `FeatureFlags`.
class SevaHomeScreen extends ConsumerStatefulWidget {
  const SevaHomeScreen({super.key});

  @override
  ConsumerState<SevaHomeScreen> createState() => _SevaHomeScreenState();
}

class _SevaHomeScreenState extends ConsumerState<SevaHomeScreen> {
  late DateTime _displayedMonth;
  late DateTime _selectedRosterDate;

  @override
  void initState() {
    super.initState();
    final nowUtc = ref.read(serverClockProvider).nowUtc();
    final ist = AppDateTimeUtils.toIstWallClock(nowUtc);
    final today = DateTime(ist.year, ist.month, ist.day);
    _displayedMonth = DateTime(today.year, today.month, 1);
    _selectedRosterDate = today;
  }

  void _changeMonth(int deltaMonths) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + deltaMonths,
        1,
      );
    });
  }

  void _onCalendarDateSelected(
    DateTime date, {
    required bool isWideLayout,
  }) {
    final state = ref.read(sevaControllerProvider);
    final controller = ref.read(sevaControllerProvider.notifier);
    final normalized = DateTime(date.year, date.month, date.day);

    setState(() {
      _selectedRosterDate = normalized;
    });

    if (!isDateInLoadedRoster(normalized, state.roster)) {
      controller.loadRosterWeek(AppDateTimeUtils.weekStartMonday(normalized));
    }
    if (FeatureFlags.sevaAvailability) {
      controller.loadAvailabilityForDate(normalized);
    }

    if (!isWideLayout) {
      context.pushNamed(
        AppRoutes.sevaDayDetailName,
        pathParameters: <String, String>{
          'date': AppDateTimeUtils.formatDateForApi(normalized),
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(sevaControllerProvider);
    final controller = ref.read(sevaControllerProvider.notifier);
    final user = ref.watch(currentUserProvider);
    final nowUtc = ref.watch(serverClockProvider).nowUtc();
    final ist = AppDateTimeUtils.toIstWallClock(nowUtc);
    final todayIst = DateTime(ist.year, ist.month, ist.day);

    final isIm = user?.isIm ?? false;
    final onBreak = user?.onBreak ?? false;
    final isTemporarilyInactive =
        user?.residenceStatus == ResidenceStatus.temporarilyInactive;
    final isNonResident =
        user?.residenceStatus == ResidenceStatus.nonResident;
    final isBlocked = isIm || onBreak || isTemporarilyInactive || isNonResident;
    final isWideLayout = !context.isCompact;

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: ResponsiveConstrainedBox(
          maxWidth: isWideLayout && state.section == SevaSection.roster
              ? 1080
              : AppBreakpoints.readableContentMaxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isIm) ...[
                const SevaStatusBanner(
                  chipLabel: 'Seva Exempt (Active IM)',
                  tone: AppStatusTone.warning,
                  icon: Icons.lock_outline,
                  message:
                      'As an active IM, you can view the weekly roster and '
                      'catalogue here, but you do not perform Seva and are '
                      'exempt from Seva requirements.',
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (onBreak) ...[
                const SevaStatusBanner(
                  chipLabel: 'Seva Paused (On Break)',
                  tone: AppStatusTone.info,
                  icon: Icons.beach_access_outlined,
                  message:
                      'You are currently On Break. New Seva bookings are '
                      'blocked while you are away. Breaks covering 4 or more '
                      'days pause the weekly minimum.',
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (isTemporarilyInactive) ...[
                const SevaStatusBanner(
                  chipLabel: 'Seva Paused (Temporarily Inactive)',
                  tone: AppStatusTone.info,
                  icon: Icons.pause_circle_outline,
                  message:
                      'Your Seva requirements are paused and you are excluded '
                      'from Seva allocation. Sadhana tracking and leaderboards '
                      'continue normally.',
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (isNonResident) ...[
                const SevaStatusBanner(
                  chipLabel: 'Non-resident Account',
                  tone: AppStatusTone.neutral,
                  icon: Icons.home_work_outlined,
                  message:
                      'Seva booking and weekly minimums apply to active '
                      'residents only. You can still view the roster and '
                      'catalogue.',
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _SectionTabs(
                selected: state.section,
                onSelected: controller.selectSection,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (state.isLoading &&
                  state.assignments.isEmpty &&
                  state.catalogue.isEmpty &&
                  state.roster == null)
                const AppSkeletonList(
                  itemCount: 4,
                  itemHeight: 88,
                  semanticLabel: 'Loading Seva details',
                )
              else if (state.errorMessage != null &&
                  state.assignments.isEmpty &&
                  state.catalogue.isEmpty &&
                  state.roster == null)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else ...[
                if (state.errorMessage != null) ...[
                  AppBentoCard(
                    borderColor: context.colorScheme.error.withValues(
                      alpha: 0.4,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          state.isOffline
                              ? Icons.wifi_off_outlined
                              : Icons.error_outline,
                          color: context.colorScheme.error,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            state.errorMessage!,
                            style: context.textTheme.bodySmall,
                          ),
                        ),
                        TextButton(
                          onPressed: controller.refresh,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                switch (state.section) {
                  SevaSection.mySevas => _MySevasSection(
                      state: state,
                      isBlocked: isBlocked,
                      blockedLabel: isIm
                          ? 'Active IM accounts are exempt from Seva.'
                          : onBreak
                              ? 'Your Seva tasks are paused while On Break.'
                              : isTemporarilyInactive
                                  ? 'Your Seva requirements are paused.'
                                  : 'Seva assignments apply to active residents.',
                      onBrowseRoster: () =>
                          controller.selectSection(SevaSection.roster),
                    ),
                  SevaSection.catalogue => _CatalogueSection(
                      catalogue: state.catalogue,
                    ),
                  SevaSection.roster => _RosterCalendarSection(
                      state: state,
                      todayIst: todayIst,
                      displayedMonth: _displayedMonth,
                      selectedDate: _selectedRosterDate,
                      isWideLayout: isWideLayout,
                      onPreviousMonth: () => _changeMonth(-1),
                      onNextMonth: () => _changeMonth(1),
                      onSelectDate: (d) => _onCalendarDateSelected(
                        d,
                        isWideLayout: isWideLayout,
                      ),
                      onChangeWeek: (monday) =>
                          controller.loadRosterWeek(monday),
                    ),
                },
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    required this.selected,
    required this.onSelected,
  });

  final SevaSection selected;
  final ValueChanged<SevaSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final section in SevaSection.values)
          ChoiceChip(
            label: Text(section.label),
            avatar: Icon(
              switch (section) {
                SevaSection.mySevas => Icons.volunteer_activism_outlined,
                SevaSection.catalogue => Icons.list_alt_outlined,
                SevaSection.roster => Icons.calendar_month_outlined,
              },
              size: 18,
            ),
            selected: selected == section,
            onSelected: (_) => onSelected(section),
          ),
      ],
    );
  }
}

class _MySevasSection extends ConsumerWidget {
  const _MySevasSection({
    required this.state,
    required this.isBlocked,
    required this.blockedLabel,
    required this.onBrowseRoster,
  });

  final SevaState state;
  final bool isBlocked;
  final String blockedLabel;
  final VoidCallback onBrowseRoster;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = state.weeklyProgress;
    final hasReplacements = FeatureFlags.sevaPeerReplacement &&
        (state.incomingReplacements.isNotEmpty ||
            state.outgoingReplacements.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (FeatureFlags.sevaWeeklyProgress && progress != null) ...[
          _WeeklyProgressCard(progress: progress),
          const SizedBox(height: AppSpacing.md),
        ],
        if (hasReplacements) ...[
          _ReplacementsSummaryCard(
            incoming: state.incomingReplacements,
            outgoing: state.outgoingReplacements,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (state.assignments.isEmpty)
          AppEmptyState(
            icon: isBlocked
                ? Icons.pause_circle_outline
                : Icons.volunteer_activism_outlined,
            title: isBlocked ? 'No active Sevas' : 'No Sevas assigned yet',
            message: isBlocked
                ? blockedLabel
                : 'Check the Roster calendar for open Sevas in your centre.',
            actionLabel: 'Open Roster',
            onAction: onBrowseRoster,
          )
        else ...[
          Text('My Sevas', style: context.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.assignments.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final assignment = state.assignments[index];
              final (tone, icon) =
                  sevaAssignmentDataChipStyle(assignment.status);
              return AppBentoCard(
                radius: AppRadius.cardSm,
                onTap: () => context.pushNamed(
                  AppRoutes.sevaAssignmentDetailName,
                  pathParameters: <String, String>{'id': assignment.id},
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            assignment.sevaName,
                            style: context.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(Icons.chevron_right, size: 20),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      formatSevaCardDate(assignment.assignmentDate),
                      style: context.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AppStatusChip(
                          label: assignment.status.label,
                          tone: tone,
                          icon: icon,
                        ),
                        if (!isBlocked &&
                            assignment.status.canReportCompletion)
                          TextButton.icon(
                            onPressed: () => showSevaCompletionSheet(
                              context: context,
                              assignment: assignment,
                              isResubmission: assignment.status.isRejected,
                            ),
                            icon: const Icon(
                              Icons.check_circle_outline,
                              size: 16,
                            ),
                            label: Text(
                              assignment.status.isRejected
                                  ? 'Resubmit'
                                  : 'Report',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _WeeklyProgressCard extends StatelessWidget {
  const _WeeklyProgressCard({required this.progress});

  final SevaWeeklyProgressData progress;

  @override
  Widget build(BuildContext context) {
    final accents = context.accentColors;
    final ratio = progress.requiredCount == 0
        ? 0.0
        : (progress.bookedCount / progress.requiredCount).clamp(0.0, 1.0);

    return AppBentoCard(
      accent: progress.minimumPaused ? accents.blue : accents.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: [
              Text('Weekly Seva Progress', style: context.textTheme.titleMedium),
              AppStatusChip(
                label: progress.minimumPaused
                    ? 'Minimum Paused'
                    : '${progress.remainingCount} remaining',
                tone: progress.minimumPaused
                    ? AppStatusTone.info
                    : AppStatusTone.success,
                icon: progress.minimumPaused
                    ? Icons.pause_circle_outline
                    : Icons.track_changes_outlined,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${progress.bookedCount} of ${progress.requiredCount} booked • '
            '${progress.awaitingVerificationCount} awaiting verification • '
            '${progress.verifiedCount} verified',
            style: context.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          AppProgressBar(
            progress: ratio,
            color: accents.green.foreground,
            semanticLabel:
                '${progress.bookedCount} of ${progress.requiredCount} weekly Sevas booked',
          ),
        ],
      ),
    );
  }
}

class _ReplacementsSummaryCard extends ConsumerWidget {
  const _ReplacementsSummaryCard({
    required this.incoming,
    required this.outgoing,
  });

  final List<SevaReplacementRequestData> incoming;
  final List<SevaReplacementRequestData> outgoing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(sevaControllerProvider.notifier);

    return AppBentoCard(
      accent: context.accentColors.purple,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Peer Replacement Requests',
            style: context.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final req in incoming) ...[
            Builder(
              builder: (context) {
                final (tone, icon) = sevaReplacementChipStyle(req.status);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${req.sevaName} • ${formatSevaCardDate(req.assignmentDate)}',
                        style: context.textTheme.bodyMedium,
                      ),
                      Text(
                        'From ${req.senderName}',
                        style: context.textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          AppStatusChip(
                            label: req.status.label,
                            tone: tone,
                            icon: icon,
                          ),
                          if (req.status == SevaReplacementStatus.pending) ...[
                            TextButton(
                              onPressed: () => controller.decideReplacement(
                                req.id,
                                const DecisionRequestDto(
                                  decision: DecisionAction.approve,
                                ),
                              ),
                              child: const Text('Accept'),
                            ),
                            TextButton(
                              onPressed: () => controller.decideReplacement(
                                req.id,
                                const DecisionRequestDto(
                                  decision: DecisionAction.reject,
                                  reason: 'Unavailable on this date',
                                ),
                              ),
                              child: const Text('Decline'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          for (final req in outgoing) ...[
            Builder(
              builder: (context) {
                final (tone, icon) = sevaReplacementChipStyle(req.status);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        '${req.sevaName} → ${req.recipientName}',
                        style: context.textTheme.bodySmall,
                      ),
                      AppStatusChip(
                        label: req.status.label,
                        tone: tone,
                        icon: icon,
                      ),
                      if (req.status == SevaReplacementStatus.pending)
                        TextButton(
                          onPressed: () => controller.cancelReplacement(req.id),
                          child: const Text('Cancel'),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _CatalogueSection extends StatelessWidget {
  const _CatalogueSection({required this.catalogue});

  final List<SevaCatalogueItem> catalogue;

  @override
  Widget build(BuildContext context) {
    if (catalogue.isEmpty) {
      return const AppEmptyState(
        icon: Icons.list_alt_outlined,
        title: 'No Seva catalogue items',
        message: 'Active Sevas for your centre will appear here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Seva Catalogue', style: context.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: catalogue.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final item = catalogue[index];
            return AppBentoCard(
              radius: AppRadius.cardSm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: context.textTheme.titleMedium),
                  if (item.description != null &&
                      item.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      item.description!,
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      AppStatusChip(
                        label: '${item.capacityPerDay}/day',
                        tone: AppStatusTone.info,
                        icon: Icons.groups_outlined,
                      ),
                      if (item.frequencyLimit != null)
                        AppStatusChip(
                          label:
                              'Max ${item.frequencyLimit!.maxDaysPerWeek}/wk',
                          tone: AppStatusTone.warning,
                          icon: Icons.event_repeat_outlined,
                        ),
                      if (item.offeringWindow != null)
                        AppStatusChip(
                          label:
                              '${item.offeringWindow!.startTimeIst}–${item.offeringWindow!.endTimeIst} IST',
                          tone: AppStatusTone.success,
                          icon: Icons.notifications_active_outlined,
                        ),
                      if (item.isCustom)
                        const AppStatusChip(
                          label: 'Custom',
                          tone: AppStatusTone.neutral,
                          icon: Icons.star_outline,
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _RosterCalendarSection extends StatelessWidget {
  const _RosterCalendarSection({
    required this.state,
    required this.todayIst,
    required this.displayedMonth,
    required this.selectedDate,
    required this.isWideLayout,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSelectDate,
    required this.onChangeWeek,
  });

  final SevaState state;
  final DateTime todayIst;
  final DateTime displayedMonth;
  final DateTime selectedDate;
  final bool isWideLayout;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<DateTime> onChangeWeek;

  @override
  Widget build(BuildContext context) {
    final loadedWeekStart = AppDateTimeUtils.weekStartMonday(
      state.roster?.weekStartDate ?? state.weekStartDate,
    );
    final markers = buildSevaCalendarMarkers(
      context: context,
      roster: state.roster,
    );

    final calendarCard = AppBentoCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (FeatureFlags.sevaWeekStatus)
            SevaWeekStatusBanner(weekStatus: state.weekStatus),
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: onPreviousMonth,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  AppDateTimeUtils.formatMonthFriendly(displayedMonth),
                  style: context.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: onNextMonth,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          AppMonthCalendar(
            monthDate: displayedMonth,
            completedDates: const <DateTime>{},
            todayIst: todayIst,
            selectedDate: selectedDate,
            highlightedWeekStart: loadedWeekStart,
            dayMarkers: markers,
            showFilledSemantics: false,
            onSelectDate: onSelectDate,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              TextButton.icon(
                onPressed: () =>
                    onChangeWeek(loadedWeekStart.subtract(const Duration(days: 7))),
                icon: const Icon(Icons.chevron_left, size: 18),
                label: const Text('Prev week'),
              ),
              Text(
                AppDateTimeUtils.formatWeekRange(loadedWeekStart),
                style: context.textTheme.bodySmall,
              ),
              TextButton.icon(
                onPressed: () =>
                    onChangeWeek(loadedWeekStart.add(const Duration(days: 7))),
                icon: const Icon(Icons.chevron_right, size: 18),
                label: const Text('Next week'),
              ),
            ],
          ),
        ],
      ),
    );

    if (!isWideLayout) return calendarCard;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: calendarCard),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 6,
          child: SevaDayDetailPane(
            date: selectedDate,
            showTitleHeader: true,
          ),
        ),
      ],
    );
  }
}

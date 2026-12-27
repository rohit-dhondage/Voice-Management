import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/seva_dtos.dart';
import '../domain/seva_models.dart';
import 'seva_controller.dart';
import 'seva_ui_helpers.dart';

/// Pushed Day Detail route for compact screens (above the navigation shell).
class SevaDayDetailScreen extends StatelessWidget {
  const SevaDayDetailScreen({
    super.key,
    required this.date,
  });

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(formatSevaDayTitle(date))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: ResponsiveConstrainedBox(
            maxWidth: AppBreakpoints.readableFormMaxWidth,
            child: SevaDayDetailPane(date: date, showTitleHeader: false),
          ),
        ),
      ),
    );
  }
}

/// Column-style Day Detail reading strictly from `WeeklySevaRosterData.cells`
/// (and `SevaAvailabilityItem` when `FeatureFlags.sevaAvailability` is on).
///
/// Uses server-authoritative `vacantCount` — never calculates
/// `capacity - list.length` on the client.
class SevaDayDetailPane extends ConsumerWidget {
  const SevaDayDetailPane({
    super.key,
    required this.date,
    this.showTitleHeader = true,
  });

  final DateTime date;
  final bool showTitleHeader;

  Future<void> _bookSeva(
    BuildContext context,
    WidgetRef ref,
    String sevaId,
    String sevaName,
  ) async {
    final result = await ref.read(sevaControllerProvider.notifier).bookSeva(
          SevaBookingCreateRequestDto(sevaId: sevaId, date: date),
        );
    if (!context.mounted) return;
    switch (result) {
      case SevaSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booked $sevaName for ${formatSevaCardDate(date)}.')),
        );
      case SevaError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sevaControllerProvider);
    final controller = ref.read(sevaControllerProvider.notifier);
    final user = ref.watch(currentUserProvider);
    final isIm = user?.isIm ?? false;
    final onBreak = user?.onBreak ?? false;
    final isTemporarilyInactive =
        user?.residenceStatus == ResidenceStatus.temporarilyInactive;
    final isNonResident =
        user?.residenceStatus == ResidenceStatus.nonResident;
    final canAttemptBooking = FeatureFlags.sevaDirectBooking &&
        !isIm &&
        !onBreak &&
        !isTemporarilyInactive &&
        !isNonResident;

    final isLoaded = isDateInLoadedRoster(date, state.roster);
    final dayCells = cellsForDate(date: date, roster: state.roster);
    final availList = FeatureFlags.sevaAvailability
        ? state.availabilityForDate(date)
        : null;
    final availBySevaId = <String, SevaAvailabilityItem>{
      if (availList != null)
        for (final item in availList) item.sevaId: item,
    };

    var totalOpen = 0;
    if (dayCells != null) {
      for (final cell in dayCells) {
        totalOpen += availBySevaId[cell.sevaId]?.vacantCount ?? cell.vacantCount;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitleHeader) ...[
          Text(formatSevaDayTitle(date), style: context.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xxs),
        ],
        if (dayCells != null) ...[
          Text(
            '$totalOpen open slot${totalOpen == 1 ? '' : 's'}',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (FeatureFlags.sevaWeekStatus)
          SevaWeekStatusBanner(weekStatus: state.weekStatus),
        if (isIm) ...[
          const SevaStatusBanner(
            chipLabel: 'Seva Exempt (Active IM)',
            tone: AppStatusTone.warning,
            icon: Icons.lock_outline,
            message: 'IM accounts do not book or perform Seva.',
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else if (onBreak) ...[
          const SevaStatusBanner(
            chipLabel: 'On Break',
            tone: AppStatusTone.info,
            icon: Icons.beach_access_outlined,
            message: 'Booking is disabled while you are On Break.',
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else if (isTemporarilyInactive) ...[
          const SevaStatusBanner(
            chipLabel: 'Seva Paused',
            tone: AppStatusTone.info,
            icon: Icons.pause_circle_outline,
            message: 'Booking is disabled while Temporarily Inactive.',
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else if (isNonResident) ...[
          const SevaStatusBanner(
            chipLabel: 'Non-resident Account',
            tone: AppStatusTone.neutral,
            icon: Icons.home_work_outlined,
            message: 'Direct Seva booking is for active residents only.',
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (state.isRosterLoading || (state.isLoading && !isLoaded))
          const AppSkeletonList(
            itemCount: 3,
            itemHeight: 96,
            semanticLabel: 'Loading day roster',
          )
        else if (state.errorMessage != null && !isLoaded)
          AppErrorState(
            message: state.errorMessage!,
            isOffline: state.isOffline,
            onRetry: () => controller.loadRosterWeek(
              AppDateTimeUtils.weekStartMonday(date),
            ),
          )
        else if (dayCells == null || dayCells.isEmpty)
          const AppEmptyState(
            icon: Icons.calendar_today_outlined,
            title: 'No Seva scheduled for this day',
            message: 'No Seva roster entries exist for this date.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: dayCells.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppSpacing.bentoGap),
            itemBuilder: (context, index) {
              final cell = dayCells[index];
              final avail = availBySevaId[cell.sevaId];
              final cat = state.catalogueItemById(cell.sevaId);
              final vacantCount = avail?.vacantCount ?? cell.vacantCount;
              final assignedNames = avail?.assignedDevoteeNames ??
                  cell.assignments
                      .map((a) => a.devoteeName)
                      .toList(growable: false);
              final canBookThis = canAttemptBooking &&
                  vacantCount > 0 &&
                  (avail == null || avail.bookable);

              return AppBentoCard(
                radius: AppRadius.cardSm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        Text(
                          cell.sevaName,
                          style: context.textTheme.titleMedium,
                        ),
                        AppStatusChip(
                          label: vacantCount > 0
                              ? '$vacantCount open'
                              : 'Full',
                          tone: vacantCount > 0
                              ? AppStatusTone.info
                              : AppStatusTone.success,
                          icon: vacantCount > 0
                              ? Icons.add_circle_outline
                              : Icons.check_circle_outline,
                        ),
                      ],
                    ),
                    if (cat?.offeringWindow != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        cat!.offeringWindow!.displayRangeIst,
                        style: context.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final name in assignedNames)
                          Chip(
                            avatar: const Icon(Icons.person_outline, size: 16),
                            label: Text(name),
                          ),
                        for (var i = 0; i < vacantCount; i++)
                          ActionChip(
                            avatar: Icon(
                              canBookThis
                                  ? Icons.add_rounded
                                  : Icons.radio_button_unchecked,
                              size: 16,
                            ),
                            label: const Text('Open'),
                            onPressed: canBookThis && !state.isMutating
                                ? () => _bookSeva(
                                      context,
                                      ref,
                                      cell.sevaId,
                                      cell.sevaName,
                                    )
                                : null,
                          ),
                      ],
                    ),
                    if (avail?.notBookableReasonCode != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        avail!.notBookableReasonCode!.label,
                        style: context.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

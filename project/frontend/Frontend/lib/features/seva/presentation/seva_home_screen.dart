import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

/// Devotee Seva screen: My Sevas & Completions, Requests, and Weekly Roster.
///
/// Enforces:
/// - Active IM is visibly exempt from Seva requests/assignments/completions.
/// - `TEMPORARILY_INACTIVE` devotees see a paused-Seva banner.
/// - Rejection reasons are displayed clearly alongside all 7 verification states.
/// - Simple completion confirmation (no photo required).
/// - Mandatory reason (min 3 chars) on confirmed assignment change requests.
class SevaHomeScreen extends ConsumerWidget {
  const SevaHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sevaControllerProvider);
    final controller = ref.read(sevaControllerProvider.notifier);
    final user = ref.watch(currentUserProvider);
    final isIm = user?.isIm ?? false;
    final isTemporarilyInactive =
        user?.residenceStatus == ResidenceStatus.temporarilyInactive;
    final isExemptOrPaused = isIm || isTemporarilyInactive;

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
              if (isIm) ...[
                const _SevaStatusBanner(
                  chipLabel: 'Seva Exempt (Active IM)',
                  tone: AppStatusTone.warning,
                  icon: Icons.lock_outline,
                  message:
                      'As an active IM, you can view the complete weekly roster '
                      'here, but you are exempt from Seva assignments, requests, '
                      'and completion reporting.',
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (isTemporarilyInactive) ...[
                const _SevaStatusBanner(
                  chipLabel: 'Seva Paused (Temporarily Inactive)',
                  tone: AppStatusTone.info,
                  icon: Icons.pause_circle_outline,
                  message:
                      'Your Seva requirements are paused and you are excluded '
                      'from Seva allocation. No deficiency is recorded. Sadhana '
                      'tracking and leaderboard eligibility continue normally.',
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _SectionSelector(
                selected: state.section,
                onSelected: controller.selectSection,
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading &&
                  state.assignments.isEmpty &&
                  state.requests.isEmpty &&
                  state.roster == null)
                const AppSkeletonList(
                  itemCount: 4,
                  itemHeight: 112,
                  semanticLabel: 'Loading Seva details',
                )
              else if (state.errorMessage != null &&
                  state.assignments.isEmpty &&
                  state.requests.isEmpty &&
                  state.roster == null)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else ...[
                if (state.errorMessage != null) ...[
                  _InlineBannerError(
                    message: state.errorMessage!,
                    isOffline: state.isOffline,
                    onRetry: controller.refresh,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                switch (state.section) {
                  SevaSection.mySevas => _MySevasSection(
                      state: state,
                      isExemptOrPaused: isExemptOrPaused,
                      isIm: isIm,
                    ),
                  SevaSection.requests => _RequestsSection(
                      state: state,
                      isExemptOrPaused: isExemptOrPaused,
                    ),
                  SevaSection.roster => _RosterSection(state: state),
                },
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SevaStatusBanner extends StatelessWidget {
  const _SevaStatusBanner({
    required this.chipLabel,
    required this.tone,
    required this.icon,
    required this.message,
  });

  final String chipLabel;
  final AppStatusTone tone;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppStatusChip(
              label: chipLabel,
              tone: tone,
              icon: icon,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineBannerError extends StatelessWidget {
  const _InlineBannerError({
    required this.message,
    required this.isOffline,
    required this.onRetry,
  });

  final String message;
  final bool isOffline;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final semanticColors = context.semanticColors;
    final colorScheme = context.colorScheme;
    final bg = isOffline
        ? semanticColors.warningContainer
        : colorScheme.errorContainer;
    final fg = isOffline
        ? semanticColors.onWarningContainer
        : colorScheme.onErrorContainer;

    return Card(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            Icon(
              isOffline ? Icons.wifi_off_outlined : Icons.error_outline,
              color: fg,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: context.textTheme.bodyMedium?.copyWith(color: fg),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            TextButton(
              onPressed: onRetry,
              child: Text('Retry', style: TextStyle(color: fg)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionSelector extends StatelessWidget {
  const _SectionSelector({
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
            selected: selected == section,
            onSelected: (_) => onSelected(section),
            avatar: Icon(
              switch (section) {
                SevaSection.mySevas => Icons.volunteer_activism_outlined,
                SevaSection.requests => Icons.edit_calendar_outlined,
                SevaSection.roster => Icons.calendar_view_week_outlined,
              },
              size: 18,
            ),
          ),
      ],
    );
  }
}

// =============================================================================
// 1. MY SEVAS & COMPLETION HISTORY
// =============================================================================

class _MySevasSection extends ConsumerWidget {
  const _MySevasSection({
    required this.state,
    required this.isExemptOrPaused,
    required this.isIm,
  });

  final SevaState state;
  final bool isExemptOrPaused;
  final bool isIm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Assigned Sevas', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        if (state.assignments.isEmpty)
          AppEmptyState(
            icon: Icons.volunteer_activism_outlined,
            title: isIm
                ? 'Exempt from Seva assignments'
                : 'No Seva assignments yet',
            message: isIm
                ? 'Active IM accounts do not perform weekly Seva. Check the Roster tab to view the community schedule.'
                : 'Once the IM allocates your weekly Seva, it will appear here with completion reporting options.',
            actionLabel: 'View Roster',
            onAction: () => ref
                .read(sevaControllerProvider.notifier)
                .selectSection(SevaSection.roster),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.assignments.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final assignment = state.assignments[index];
              return _AssignmentCard(
                assignment: assignment,
                canAct: !isExemptOrPaused,
                isMutating: state.isMutating,
                slots: state.slots,
              );
            },
          ),
        const SizedBox(height: AppSpacing.lg),
        Text('Completion History', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Only Verified and Late – Verified reports count officially. '
          'Rejected reports include the IM’s mandatory reason.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.completions.isEmpty)
          const AppEmptyState(
            icon: Icons.history_outlined,
            title: 'No completion reports yet',
            message:
                'When you report Seva completion, verification updates will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.completions.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final completion = state.completions[index];
              final assignment = state.assignmentById(completion.assignmentId);
              return _CompletionCard(
                completion: completion,
                assignmentTitle: assignment?.sevaName ?? 'Past Seva Assignment',
                assignmentDateLabel: assignment != null
                    ? AppDateTimeUtils.formatDayAndShortDate(
                        assignment.assignmentDate,
                      )
                    : null,
              );
            },
          ),
      ],
    );
  }
}

class _AssignmentCard extends ConsumerWidget {
  const _AssignmentCard({
    required this.assignment,
    required this.canAct,
    required this.isMutating,
    required this.slots,
  });

  final SevaAssignment assignment;
  final bool canAct;
  final bool isMutating;
  final List<SevaSlot> slots;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final offeringWindow = assignment.offeringNotificationWindow;
    final canReport = canAct &&
        (assignment.status == SevaAssignmentStatus.assigned ||
            assignment.status == SevaAssignmentStatus.rejected);
    final canRequestChange =
        canAct && assignment.status == SevaAssignmentStatus.assigned;

    final (tone, icon) = _assignmentChipStyle(assignment.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(assignment.sevaName, style: textTheme.titleMedium),
                AppStatusChip(
                  label: assignment.status.label,
                  tone: tone,
                  icon: icon,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            _MetadataRow(
              icon: Icons.event_outlined,
              text: AppDateTimeUtils.formatDayAndShortDate(
                assignment.assignmentDate,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            _MetadataRow(
              icon: Icons.schedule_outlined,
              text:
                  '${assignment.slot.name} (${assignment.slot.startTime} – ${assignment.slot.endTime} IST)',
            ),
            if (offeringWindow != null) ...[
              const SizedBox(height: AppSpacing.xs),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: context.semanticColors.infoContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.notifications_active_outlined,
                        size: 18,
                        color: context.semanticColors.onInfoContainer,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Offering window: $offeringWindow. '
                          'TODO: Window boundary inclusivity TBD.',
                          style: textTheme.bodySmall?.copyWith(
                            color: context.semanticColors.onInfoContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (canReport || canRequestChange) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  if (canReport)
                    AppPrimaryButton(
                      label: assignment.status == SevaAssignmentStatus.rejected
                          ? 'Resubmit Completion'
                          : 'Report Completion',
                      icon: Icons.task_alt_outlined,
                      expand: false,
                      isLoading: isMutating,
                      onPressed: () => _showReportCompletionSheet(
                        context: context,
                        ref: ref,
                        assignment: assignment,
                      ),
                    ),
                  if (canRequestChange)
                    AppSecondaryButton(
                      label: 'Request Change',
                      icon: Icons.swap_horiz_outlined,
                      expand: false,
                      onPressed: isMutating
                          ? null
                          : () => _showChangeRequestSheet(
                                context: context,
                                ref: ref,
                                assignment: assignment,
                                slots: slots,
                              ),
                    ),
                ],
              ),
            ] else if (!canAct) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Actions are disabled while your account is exempt or paused.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompletionCard extends StatelessWidget {
  const _CompletionCard({
    required this.completion,
    required this.assignmentTitle,
    this.assignmentDateLabel,
  });

  final SevaCompletion completion;
  final String assignmentTitle;
  final String? assignmentDateLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final (tone, icon) = _verificationChipStyle(completion.verificationStatus);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(assignmentTitle, style: textTheme.titleSmall),
                AppStatusChip(
                  label: completion.verificationStatus.label,
                  tone: tone,
                  icon: icon,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            if (assignmentDateLabel != null) ...[
              _MetadataRow(
                icon: Icons.event_outlined,
                text: 'Assigned: $assignmentDateLabel',
              ),
              const SizedBox(height: AppSpacing.xxs),
            ],
            _MetadataRow(
              icon: Icons.access_time_outlined,
              text:
                  'Reported: ${AppDateTimeUtils.formatDateTimeIst(completion.reportedAt)}',
            ),
            if (completion.remarks != null &&
                completion.remarks!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Note: ${completion.remarks}',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (completion.isRejected &&
                completion.rejectionReason != null &&
                completion.rejectionReason!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.feedback_outlined,
                        size: 18,
                        color: colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'IM Rejection Reason: ${completion.rejectionReason}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 2. REQUESTS SECTION
// =============================================================================

class _RequestsSection extends ConsumerWidget {
  const _RequestsSection({
    required this.state,
    required this.isExemptOrPaused,
  });

  final SevaState state;
  final bool isExemptOrPaused;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('My Seva Requests', style: textTheme.titleMedium),
            if (!isExemptOrPaused)
              AppPrimaryButton(
                label: 'New Seva Request',
                icon: Icons.add,
                expand: false,
                onPressed: state.isMutating
                    ? null
                    : () => _showSevaRequestSheet(
                          context: context,
                          ref: ref,
                          catalogue: state.catalogue,
                          slots: state.slots,
                        ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Pending requests can be edited or withdrawn. The IM makes final '
          'allocations and may assign an alternative Seva.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.requests.isEmpty)
          AppEmptyState(
            icon: Icons.edit_calendar_outlined,
            title: 'No Seva requests yet',
            message: isExemptOrPaused
                ? 'Seva requests are unavailable while exempt or paused.'
                : 'Submit a weekly Seva request for the IM to review.',
            actionLabel: isExemptOrPaused ? null : 'New Seva Request',
            onAction: isExemptOrPaused
                ? null
                : () => _showSevaRequestSheet(
                      context: context,
                      ref: ref,
                      catalogue: state.catalogue,
                      slots: state.slots,
                    ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final request = state.requests[index];
              return _RequestCard(
                request: request,
                canAct: !isExemptOrPaused && request.canModify,
                isMutating: state.isMutating,
                catalogue: state.catalogue,
                slots: state.slots,
              );
            },
          ),
      ],
    );
  }
}

class _RequestCard extends ConsumerWidget {
  const _RequestCard({
    required this.request,
    required this.canAct,
    required this.isMutating,
    required this.catalogue,
    required this.slots,
  });

  final SevaRequest request;
  final bool canAct;
  final bool isMutating;
  final List<SevaCatalogueItem> catalogue;
  final List<SevaSlot> slots;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final (tone, icon) = _requestChipStyle(request.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(request.sevaName, style: textTheme.titleMedium),
                AppStatusChip(
                  label: request.status.label,
                  tone: tone,
                  icon: icon,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            _MetadataRow(
              icon: Icons.event_outlined,
              text: AppDateTimeUtils.formatDayAndShortDate(
                request.requestedDate,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            _MetadataRow(
              icon: Icons.schedule_outlined,
              text: 'Slot: ${request.slotName}',
            ),
            const SizedBox(height: AppSpacing.xxs),
            _MetadataRow(
              icon: Icons.access_time_outlined,
              text:
                  'Submitted: ${AppDateTimeUtils.formatDateTimeIst(request.createdAt)}',
            ),
            if (request.remarks != null &&
                request.remarks!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Remarks: ${request.remarks}',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (request.status == SevaRequestStatus.alternativeSevaAssigned) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'An alternative Seva was assigned by the IM. Check My Sevas or the Weekly Roster for your confirmed slot.',
                style: textTheme.bodySmall?.copyWith(
                  color: context.semanticColors.onInfoContainer,
                ),
              ),
            ],
            if (canAct) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppSecondaryButton(
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    expand: false,
                    onPressed: isMutating
                        ? null
                        : () => _showSevaRequestSheet(
                              context: context,
                              ref: ref,
                              catalogue: catalogue,
                              slots: slots,
                              existing: request,
                            ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Withdraw request for ${request.sevaName}',
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(color: colorScheme.error),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 20),
                      label: const Text('Withdraw'),
                      onPressed: isMutating
                          ? null
                          : () => _confirmWithdraw(
                                context: context,
                                ref: ref,
                                request: request,
                              ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _confirmWithdraw({
    required BuildContext context,
    required WidgetRef ref,
    required SevaRequest request,
  }) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Withdraw Seva request?',
      message:
          'Your pending request for ${request.sevaName} on '
          '${AppDateTimeUtils.formatDateFriendly(request.requestedDate)} will be '
          'marked as Withdrawn. You can submit a new request later.',
      confirmLabel: 'Withdraw',
      cancelLabel: 'Keep Request',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref
        .read(sevaControllerProvider.notifier)
        .withdrawRequest(request.id);
    if (!context.mounted) return;

    switch (result) {
      case SevaSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seva request withdrawn.')),
        );
      case SevaError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }
}

// =============================================================================
// 3. WEEKLY ROSTER SECTION
// =============================================================================

class _RosterSection extends ConsumerWidget {
  const _RosterSection({required this.state});

  final SevaState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(sevaControllerProvider.notifier);
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final weekStart = state.weekStartDate;
    final days = List<DateTime>.generate(
      7,
      (i) => weekStart.add(Duration(days: i)),
    );
    final filtered = state.filteredRosterAssignments;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous week',
                      onPressed: state.isRosterLoading
                          ? null
                          : () => controller.loadRosterWeek(
                                weekStart.subtract(const Duration(days: 7)),
                              ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            AppDateTimeUtils.formatWeekRange(weekStart),
                            style: textTheme.titleSmall,
                            textAlign: TextAlign.center,
                          ),
                          Text(
                            'Monday – Sunday (IST)',
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next week',
                      onPressed: state.isRosterLoading
                          ? null
                          : () => controller.loadRosterWeek(
                                weekStart.add(const Duration(days: 7)),
                              ),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: state.selectedRosterDay == null,
                      onSelected: (_) => controller.selectRosterDay(null),
                    ),
                    for (final day in days)
                      ChoiceChip(
                        label: Text(AppDateTimeUtils.formatDateShort(day)),
                        selected: state.selectedRosterDay != null &&
                            state.selectedRosterDay!.year == day.year &&
                            state.selectedRosterDay!.month == day.month &&
                            state.selectedRosterDay!.day == day.day,
                        onSelected: (_) => controller.selectRosterDay(day),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.isRosterLoading)
          const AppSkeletonList(
            itemCount: 3,
            itemHeight: 88,
            semanticLabel: 'Loading weekly roster',
          )
        else if (filtered.isEmpty)
          AppEmptyState(
            icon: Icons.calendar_today_outlined,
            title: 'No Seva entries for this selection',
            message: state.selectedRosterDay == null
                ? 'The IM has not published any assignments for this week yet.'
                : 'No Seva assignments scheduled for ${AppDateTimeUtils.formatDayAndShortDate(state.selectedRosterDay!)}.',
            actionLabel:
                state.selectedRosterDay != null ? 'Show All Days' : null,
            onAction: state.selectedRosterDay != null
                ? () => controller.selectRosterDay(null)
                : null,
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final item = filtered[index];
              final (tone, icon) = _assignmentChipStyle(item.status);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(item.sevaName, style: textTheme.titleSmall),
                          AppStatusChip(
                            label: item.status.label,
                            tone: tone,
                            icon: icon,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _MetadataRow(
                        icon: Icons.person_outline,
                        text: item.devoteeName,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      _MetadataRow(
                        icon: Icons.event_outlined,
                        text: AppDateTimeUtils.formatDayAndShortDate(
                          item.assignmentDate,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      _MetadataRow(
                        icon: Icons.schedule_outlined,
                        text:
                            '${item.slot.name} (${item.slot.startTime} – ${item.slot.endTime} IST)',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'TODO: Final Seva catalogue & slot capacity rules await Seva workbook confirmation in openapi.yaml.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// =============================================================================
// BOTTOM SHEETS
// =============================================================================

Future<void> _showSevaRequestSheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<SevaCatalogueItem> catalogue,
  required List<SevaSlot> slots,
  SevaRequest? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _SevaRequestSheet(
      catalogue: catalogue.where((c) => c.active).toList(growable: false),
      slots: slots.where((s) => s.active).toList(growable: false),
      existing: existing,
    ),
  );
}

class _SevaRequestSheet extends ConsumerStatefulWidget {
  const _SevaRequestSheet({
    required this.catalogue,
    required this.slots,
    this.existing,
  });

  final List<SevaCatalogueItem> catalogue;
  final List<SevaSlot> slots;
  final SevaRequest? existing;

  @override
  ConsumerState<_SevaRequestSheet> createState() => _SevaRequestSheetState();
}

class _SevaRequestSheetState extends ConsumerState<_SevaRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _remarksController;
  String? _selectedSevaId;
  String? _selectedSlotId;
  late DateTime _selectedDate;
  String? _submitError;
  Map<String, String> _fieldErrors = const <String, String>{};
  bool _isSubmitting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedSevaId = existing?.sevaId ??
        (widget.catalogue.isNotEmpty ? widget.catalogue.first.id : null);
    _selectedSlotId = existing?.slotId ??
        (widget.slots.isNotEmpty ? widget.slots.first.id : null);
    _selectedDate = existing?.requestedDate ?? AppDateTimeUtils.todayIstDate();
    _remarksController = TextEditingController(text: existing?.remarks ?? '');
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = AppDateTimeUtils.todayIstDate();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today.subtract(const Duration(days: 7)),
      lastDate: today.add(const Duration(days: 60)),
      helpText: 'Select Seva Date (IST)',
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _submitError = null;
      _fieldErrors = const <String, String>{};
    });
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSevaId == null || _selectedSlotId == null) {
      setState(() => _submitError = 'Please select both a Seva and a slot.');
      return;
    }

    setState(() => _isSubmitting = true);
    final controller = ref.read(sevaControllerProvider.notifier);
    final remarks = _remarksController.text.trim();

    final SevaResult<SevaRequest> result;
    if (_isEditing) {
      result = await controller.updateRequest(
        widget.existing!.id,
        SevaRequestUpdateDto(
          sevaId: _selectedSevaId,
          slotId: _selectedSlotId,
          requestedDate: _selectedDate,
          remarks: remarks,
        ),
      );
    } else {
      result = await controller.createRequest(
        SevaRequestCreateDto(
          sevaId: _selectedSevaId!,
          slotId: _selectedSlotId!,
          requestedDate: _selectedDate,
          remarks: remarks.isEmpty ? null : remarks,
        ),
      );
    }

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case SevaSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Seva request updated.'
                  : 'Seva request submitted for IM review.',
            ),
          ),
        );
      case SevaError(:final failure):
        setState(() {
          _submitError = failure.message;
          _fieldErrors = failure.fieldErrors;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Edit Seva Request' : 'New Seva Request',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Choose your preferred Seva, slot, and date. Final allocation '
                'is decided by the IM.',
                style: textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _selectedSevaId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Seva *',
                  errorText: _fieldErrors['sevaId'],
                ),
                items: [
                  for (final item in widget.catalogue)
                    DropdownMenuItem<String>(
                      value: item.id,
                      child: Text(
                        item.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (val) => setState(() => _selectedSevaId = val),
                validator: (val) =>
                    val == null ? 'Please select a Seva.' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _selectedSlotId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Slot *',
                  errorText: _fieldErrors['slotId'],
                ),
                items: [
                  for (final slot in widget.slots)
                    DropdownMenuItem<String>(
                      value: slot.id,
                      child: Text(
                        slot.vacantCount != null
                            ? '${slot.name} (${slot.startTime}–${slot.endTime}) • ${slot.vacantCount} vacant'
                            : '${slot.name} (${slot.startTime}–${slot.endTime})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (val) => setState(() => _selectedSlotId = val),
                validator: (val) =>
                    val == null ? 'Please select a slot.' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(
                label:
                    'Date: ${AppDateTimeUtils.formatDayAndShortDate(_selectedDate)} (IST)',
                icon: Icons.calendar_today_outlined,
                onPressed: _isSubmitting ? null : _pickDate,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Remarks (Optional)',
                controller: _remarksController,
                hintText: 'Add timing preference or note for the IM',
                maxLength: 500,
                maxLines: 3,
                minLines: 2,
                enabled: !_isSubmitting,
                errorText: _fieldErrors['remarks'],
                textInputAction: TextInputAction.done,
              ),
              if (_submitError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _submitError!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                label: _isEditing ? 'Save Changes' : 'Submit Request',
                icon: Icons.send_outlined,
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showReportCompletionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required SevaAssignment assignment,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _ReportCompletionSheet(assignment: assignment),
  );
}

class _ReportCompletionSheet extends ConsumerStatefulWidget {
  const _ReportCompletionSheet({required this.assignment});

  final SevaAssignment assignment;

  @override
  ConsumerState<_ReportCompletionSheet> createState() =>
      _ReportCompletionSheetState();
}

class _ReportCompletionSheetState
    extends ConsumerState<_ReportCompletionSheet> {
  final _remarksController = TextEditingController();
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    final remarks = _remarksController.text.trim();
    final result = await ref
        .read(sevaControllerProvider.notifier)
        .reportCompletion(
          widget.assignment.id,
          SevaCompletionReportRequestDto(
            completed: true,
            remarks: remarks.isEmpty ? null : remarks,
          ),
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case SevaSuccess(:final value):
        Navigator.of(context).pop();
        final isLate = value.verificationStatus ==
            SevaVerificationStatus.lateAwaitingVerification;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isLate
                  ? 'Late completion reported and sent to IM for verification.'
                  : 'Completion reported and sent to IM for verification.',
            ),
          ),
        );
      case SevaError(:final failure):
        setState(() => _submitError = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Report Seva Completion', style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${widget.assignment.sevaName} • '
              '${AppDateTimeUtils.formatDayAndShortDate(widget.assignment.assignmentDate)}',
              style: textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'No photo is required. The IM will review and verify your report.',
              style: textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Remarks (Optional)',
              controller: _remarksController,
              hintText: 'Any note for the IM',
              maxLength: 500,
              maxLines: 3,
              minLines: 2,
              enabled: !_isSubmitting,
            ),
            if (_submitError != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _submitError!,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppPrimaryButton(
              label: 'Confirm Completed',
              icon: Icons.check_circle_outline,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showChangeRequestSheet({
  required BuildContext context,
  required WidgetRef ref,
  required SevaAssignment assignment,
  required List<SevaSlot> slots,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => _ChangeRequestSheet(
      assignment: assignment,
      slots: slots.where((s) => s.active).toList(growable: false),
    ),
  );
}

class _ChangeRequestSheet extends ConsumerStatefulWidget {
  const _ChangeRequestSheet({
    required this.assignment,
    required this.slots,
  });

  final SevaAssignment assignment;
  final List<SevaSlot> slots;

  @override
  ConsumerState<_ChangeRequestSheet> createState() =>
      _ChangeRequestSheetState();
}

class _ChangeRequestSheetState extends ConsumerState<_ChangeRequestSheet> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  String? _requestedSlotId;
  DateTime? _requestedDate;
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final base = widget.assignment.assignmentDate;
    final today = AppDateTimeUtils.todayIstDate();
    final picked = await showDatePicker(
      context: context,
      initialDate: _requestedDate ?? (base.isBefore(today) ? today : base),
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      helpText: 'Preferred New Date (IST)',
    );
    if (picked != null && mounted) {
      setState(() {
        _requestedDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _submitError = null;
      _fieldErrors = const <String, String>{};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final result = await ref
        .read(sevaControllerProvider.notifier)
        .createChangeRequest(
          widget.assignment.id,
          SevaAssignmentChangeRequestCreateDto(
            requestedSlotId: _requestedSlotId,
            requestedDate: _requestedDate,
            reason: _reasonController.text.trim(),
          ),
        );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case SevaSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Change request sent to IM. Your current Seva stays confirmed until approved.',
            ),
          ),
        );
      case SevaError(:final failure):
        setState(() {
          _submitError = failure.message;
          _fieldErrors = failure.fieldErrors;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Request Assignment Change', style: textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Your confirmed assignment (${widget.assignment.sevaName}) stays '
                'active while the IM reviews this request.',
                style: textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String?>(
                initialValue: _requestedSlotId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Preferred Slot (Optional)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('No slot preference'),
                  ),
                  for (final slot in widget.slots)
                    DropdownMenuItem<String?>(
                      value: slot.id,
                      child: Text(
                        '${slot.name} (${slot.startTime}–${slot.endTime})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (val) => setState(() => _requestedSlotId = val),
              ),
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(
                label: _requestedDate == null
                    ? 'Select Preferred Date (Optional)'
                    : 'Preferred Date: ${AppDateTimeUtils.formatDayAndShortDate(_requestedDate!)} (IST)',
                icon: Icons.calendar_today_outlined,
                onPressed: _isSubmitting ? null : _pickDate,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Reason',
                isRequired: true,
                controller: _reasonController,
                hintText: 'Explain why you need to change this assignment',
                maxLength: 500,
                maxLines: 3,
                minLines: 2,
                enabled: !_isSubmitting,
                errorText: _fieldErrors['reason'],
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'A reason is required to request a change.';
                  }
                  if (trimmed.length < 3) {
                    return 'Reason must be at least 3 characters.';
                  }
                  return null;
                },
              ),
              if (_submitError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _submitError!,
                  style: textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                label: 'Submit Change Request',
                icon: Icons.send_outlined,
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// HELPERS
// =============================================================================

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Row(
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: context.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

(AppStatusTone, IconData) _requestChipStyle(SevaRequestStatus status) =>
    switch (status) {
      SevaRequestStatus.pending => (
          AppStatusTone.warning,
          Icons.hourglass_top_outlined,
        ),
      SevaRequestStatus.assigned => (
          AppStatusTone.success,
          Icons.check_circle_outline,
        ),
      SevaRequestStatus.alternativeSevaAssigned => (
          AppStatusTone.info,
          Icons.swap_horiz_outlined,
        ),
      SevaRequestStatus.rejected => (
          AppStatusTone.error,
          Icons.cancel_outlined,
        ),
      SevaRequestStatus.withdrawn => (
          AppStatusTone.neutral,
          Icons.remove_circle_outline,
        ),
    };

(AppStatusTone, IconData) _assignmentChipStyle(SevaAssignmentStatus status) =>
    switch (status) {
      SevaAssignmentStatus.assigned => (
          AppStatusTone.info,
          Icons.event_available_outlined,
        ),
      SevaAssignmentStatus.completedReported => (
          AppStatusTone.warning,
          Icons.hourglass_top_outlined,
        ),
      SevaAssignmentStatus.verified => (
          AppStatusTone.success,
          Icons.verified_outlined,
        ),
      SevaAssignmentStatus.rejected => (
          AppStatusTone.error,
          Icons.error_outline,
        ),
      SevaAssignmentStatus.cancelled => (
          AppStatusTone.neutral,
          Icons.block_outlined,
        ),
    };

(AppStatusTone, IconData) _verificationChipStyle(
  SevaVerificationStatus status,
) =>
    switch (status) {
      SevaVerificationStatus.notReported => (
          AppStatusTone.neutral,
          Icons.radio_button_unchecked,
        ),
      SevaVerificationStatus.awaitingVerification => (
          AppStatusTone.warning,
          Icons.hourglass_top_outlined,
        ),
      SevaVerificationStatus.verified => (
          AppStatusTone.success,
          Icons.verified_outlined,
        ),
      SevaVerificationStatus.rejected => (
          AppStatusTone.error,
          Icons.cancel_outlined,
        ),
      SevaVerificationStatus.lateAwaitingVerification => (
          AppStatusTone.warning,
          Icons.schedule_send_outlined,
        ),
      SevaVerificationStatus.lateVerified => (
          AppStatusTone.success,
          Icons.check_circle_outline,
        ),
      SevaVerificationStatus.lateRejected => (
          AppStatusTone.error,
          Icons.error_outline,
        ),
    };

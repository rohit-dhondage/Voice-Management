import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/models/decision_request.dart';
import '../../../shared/widgets/widgets.dart';
import '../../seva/domain/seva_models.dart';
import '../data/im_dtos.dart';
import '../data/mock_im_repository.dart';
import '../domain/im_models.dart';
import 'im_controller.dart';

/// IM Seva Management Dashboard strictly following `openapi.yaml` (v0.2.0).
///
/// Covers:
/// - Incoming request allocation (requested or alternative Seva)
/// - Completion report verification (mandatory reason on reject)
/// - Confirmed assignment change request decisions (mandatory reason on reject)
/// - Slot capacity & active status management
/// - Shortages monitor
/// - `[Proposed]` read-only IM Appointment status & history
class ImDashboardScreen extends ConsumerWidget {
  const ImDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(imControllerProvider);
    final controller = ref.read(imControllerProvider.notifier);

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
              if (state.dashboard != null) ...[
                _ImSummaryCard(dashboard: state.dashboard!),
                const SizedBox(height: AppSpacing.md),
              ],
              _ImSectionSelector(
                selected: state.section,
                onSelected: controller.selectSection,
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading && state.dashboard == null)
                const AppSkeletonList(
                  itemCount: 4,
                  itemHeight: 96,
                  semanticLabel: 'Loading IM dashboard',
                )
              else if (state.errorMessage != null && state.dashboard == null)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else
                switch (state.section) {
                  ImSection.requests => _ImRequestsSection(state: state),
                  ImSection.completions => _ImCompletionsSection(state: state),
                  ImSection.changes => _ImChangesSection(state: state),
                  ImSection.slots => _ImSlotsSection(state: state),
                  ImSection.shortages => _ImShortagesSection(state: state),
                  ImSection.appointment => _ImAppointmentSection(state: state),
                },
            ],
          ),
        ),
      ),
    );
  }
}

class _ImSummaryCard extends StatelessWidget {
  const _ImSummaryCard({required this.dashboard});

  final ImDashboardData dashboard;

  @override
  Widget build(BuildContext context) {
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
                Text(
                  'IM Seva Management',
                  style: context.textTheme.titleMedium,
                ),
                const AppStatusChip(
                  label: 'Active IM • Seva Exempt',
                  tone: AppStatusTone.warning,
                  icon: Icons.verified_user_outlined,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _ImStatPill(
                  label: 'Pending Req',
                  value: '${dashboard.pendingRequestsCount}',
                  icon: Icons.inbox_outlined,
                ),
                _ImStatPill(
                  label: 'Verify Queue',
                  value: '${dashboard.pendingCompletionsCount}',
                  icon: Icons.task_alt_outlined,
                ),
                _ImStatPill(
                  label: 'Change Req',
                  value: '${dashboard.pendingChangeRequestsCount}',
                  icon: Icons.swap_horiz_outlined,
                ),
                _ImStatPill(
                  label: 'Shortages',
                  value: '${dashboard.activeShortagesCount}',
                  icon: Icons.warning_amber_outlined,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ImStatPill extends StatelessWidget {
  const _ImStatPill({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: colorScheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(value, style: textTheme.titleMedium),
                  Text(
                    label,
                    softWrap: true,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImSectionSelector extends StatelessWidget {
  const _ImSectionSelector({
    required this.selected,
    required this.onSelected,
  });

  final ImSection selected;
  final ValueChanged<ImSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final section in ImSection.values)
          ChoiceChip(
            label: Text(section.label),
            selected: selected == section,
            onSelected: (_) => onSelected(section),
          ),
      ],
    );
  }
}

// =============================================================================
// 1. SEVA REQUESTS & ALLOCATION
// =============================================================================

class _ImRequestsSection extends ConsumerWidget {
  const _ImRequestsSection({required this.state});

  final ImState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Incoming Seva Requests', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Allocate the requested Seva or assign an alternative Seva. '
          'IM accounts cannot be assigned Seva.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.requests.isEmpty)
          const AppEmptyState(
            icon: Icons.inbox_outlined,
            title: 'No incoming requests',
            message: 'Devotee Seva requests for your centre appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.requests.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final req = state.requests[index];
              final isPending = req.status == SevaRequestStatus.pending;
              final tone = switch (req.status) {
                SevaRequestStatus.pending => AppStatusTone.warning,
                SevaRequestStatus.assigned => AppStatusTone.success,
                SevaRequestStatus.alternativeSevaAssigned => AppStatusTone.info,
                SevaRequestStatus.rejected => AppStatusTone.error,
                SevaRequestStatus.withdrawn => AppStatusTone.neutral,
              };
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
                          Text(req.devoteeName, style: textTheme.titleSmall),
                          AppStatusChip(label: req.status.label, tone: tone),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${req.sevaName} • ${req.slotName} • '
                        '${AppDateTimeUtils.formatDayAndShortDate(req.requestedDate)}',
                        style: textTheme.bodyMedium,
                      ),
                      if (req.remarks != null && req.remarks!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Remarks: ${req.remarks}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (isPending) ...[
                        const SizedBox(height: AppSpacing.sm),
                        AppPrimaryButton(
                          label: 'Allocate Seva',
                          icon: Icons.assignment_turned_in_outlined,
                          expand: false,
                          onPressed: state.isMutating
                              ? null
                              : () => _showAllocateSheet(
                                    context: context,
                                    request: req,
                                    slots: state.slots,
                                  ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

Future<void> _showAllocateSheet({
  required BuildContext context,
  required SevaRequest request,
  required List<SevaSlot> slots,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AllocateSheet(request: request, slots: slots),
  );
}

class _AllocateSheet extends ConsumerStatefulWidget {
  const _AllocateSheet({
    required this.request,
    required this.slots,
  });

  final SevaRequest request;
  final List<SevaSlot> slots;

  @override
  ConsumerState<_AllocateSheet> createState() => _AllocateSheetState();
}

class _AllocateSheetState extends ConsumerState<_AllocateSheet> {
  late String _selectedSevaId;
  late String _selectedSlotId;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedSevaId = widget.request.sevaId;
    _selectedSlotId = widget.request.slotId;
  }

  bool get _isAlternative =>
      _selectedSevaId != widget.request.sevaId ||
      _selectedSlotId != widget.request.slotId;

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    final res = await ref
        .read(imControllerProvider.notifier)
        .allocateAssignment(
          SevaAssignmentCreateRequestDto(
            devoteeId: widget.request.devoteeId,
            sevaId: _selectedSevaId,
            slotId: _selectedSlotId,
            assignmentDate: widget.request.requestedDate,
            requestId: widget.request.id,
          ),
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    switch (res) {
      case ImSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isAlternative
                  ? 'Alternative Seva allocated (ALTERNATIVE_SEVA_ASSIGNED).'
                  : 'Requested Seva allocated.',
            ),
          ),
        );
      case ImError(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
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
            Text(
              'Allocate Seva — ${widget.request.devoteeName}',
              style: context.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Date: ${AppDateTimeUtils.formatDayAndShortDate(widget.request.requestedDate)} (IST)',
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedSevaId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Assign Seva'),
              items: [
                for (final item in MockImRepository.catalogue)
                  DropdownMenuItem<String>(
                    value: item.id,
                    child: Text(item.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (v) {
                      if (v != null) setState(() => _selectedSevaId = v);
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedSlotId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Assign Slot'),
              items: [
                for (final slot in widget.slots)
                  DropdownMenuItem<String>(
                    value: slot.id,
                    child: Text(
                      '${slot.name} (${slot.startTime}–${slot.endTime})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (v) {
                      if (v != null) setState(() => _selectedSlotId = v);
                    },
            ),
            if (_isAlternative) ...[
              const SizedBox(height: AppSpacing.sm),
              const AppStatusChip(
                label: 'Will mark request: Alternative Assigned',
                tone: AppStatusTone.info,
                icon: Icons.swap_horiz_outlined,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _error!,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppPrimaryButton(
              label: _isAlternative
                  ? 'Assign Alternative Seva'
                  : 'Confirm Allocation',
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 2. COMPLETION VERIFICATION QUEUE
// =============================================================================

class _ImCompletionsSection extends ConsumerWidget {
  const _ImCompletionsSection({required this.state});

  final ImState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pending Completion Reports', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Verify or reject devotee reports. Rejection requires a mandatory reason.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.completions.isEmpty)
          const AppEmptyState(
            icon: Icons.task_alt_outlined,
            title: 'No pending completions',
            message: 'All submitted Seva completions have been reviewed.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.completions.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final c = state.completions[index];
              final isLate = c.verificationStatus ==
                  SevaVerificationStatus.lateAwaitingVerification;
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
                          Text(
                            'Seva Report #${index + 1}',
                            style: textTheme.titleSmall,
                          ),
                          AppStatusChip(
                            label: c.verificationStatus.label,
                            tone: AppStatusTone.warning,
                            icon: isLate
                                ? Icons.schedule_send_outlined
                                : Icons.hourglass_top_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Reported: ${AppDateTimeUtils.formatDateTimeIst(c.reportedAt)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (c.remarks != null && c.remarks!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text('Remarks: ${c.remarks}', style: textTheme.bodyMedium),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          AppPrimaryButton(
                            label: 'Verify',
                            icon: Icons.verified_outlined,
                            expand: false,
                            onPressed: state.isMutating
                                ? null
                                : () => _decide(
                                      context: context,
                                      ref: ref,
                                      id: c.id,
                                      action: DecisionAction.approve,
                                    ),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colorScheme.error,
                              side: BorderSide(color: colorScheme.error),
                            ),
                            icon: const Icon(Icons.close, size: 20),
                            label: const Text('Reject'),
                            onPressed: state.isMutating
                                ? null
                                : () => _decide(
                                      context: context,
                                      ref: ref,
                                      id: c.id,
                                      action: DecisionAction.reject,
                                    ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Future<void> _decide({
    required BuildContext context,
    required WidgetRef ref,
    required String id,
    required DecisionAction action,
  }) async {
    final dto = await showAppDecisionSheet(
      context: context,
      action: action,
      title: action == DecisionAction.approve
          ? 'Verify Completion Report'
          : 'Reject Completion Report',
      subtitle: action == DecisionAction.approve
          ? 'This report will count officially toward weekly Seva requirements.'
          : 'A clear rejection reason is mandatory so the devotee can resubmit.',
    );
    if (dto == null || !context.mounted) return;
    final res = await ref
        .read(imControllerProvider.notifier)
        .decideCompletion(id, dto);
    if (!context.mounted) return;
    switch (res) {
      case ImSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == DecisionAction.approve
                  ? 'Completion verified.'
                  : 'Completion rejected with reason.',
            ),
          ),
        );
      case ImError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }
}

// =============================================================================
// 3. CHANGE REQUESTS
// =============================================================================

class _ImChangesSection extends ConsumerWidget {
  const _ImChangesSection({required this.state});

  final ImState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Assignment Change Requests', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (state.changeRequests.isEmpty)
          const AppEmptyState(
            icon: Icons.swap_horiz_outlined,
            title: 'No change requests',
            message: 'Confirmed Seva change requests appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.changeRequests.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final chg = state.changeRequests[index];
              final isPending = chg.status == 'PENDING';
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
                          Text('Change Request', style: textTheme.titleSmall),
                          AppStatusChip(
                            label: chg.status,
                            tone: switch (chg.status) {
                              'APPROVED' => AppStatusTone.success,
                              'REJECTED' => AppStatusTone.error,
                              _ => AppStatusTone.warning,
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text('Reason: ${chg.reason}', style: textTheme.bodyMedium),
                      if (chg.requestedDate != null)
                        Text(
                          'Requested Date: ${AppDateTimeUtils.formatDayAndShortDate(chg.requestedDate!)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (isPending) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            AppPrimaryButton(
                              label: 'Approve',
                              icon: Icons.check,
                              expand: false,
                              onPressed: state.isMutating
                                  ? null
                                  : () => _decide(
                                        context: context,
                                        ref: ref,
                                        id: chg.id,
                                        action: DecisionAction.approve,
                                      ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colorScheme.error,
                                side: BorderSide(color: colorScheme.error),
                              ),
                              icon: const Icon(Icons.close, size: 20),
                              label: const Text('Reject'),
                              onPressed: state.isMutating
                                  ? null
                                  : () => _decide(
                                        context: context,
                                        ref: ref,
                                        id: chg.id,
                                        action: DecisionAction.reject,
                                      ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Future<void> _decide({
    required BuildContext context,
    required WidgetRef ref,
    required String id,
    required DecisionAction action,
  }) async {
    final dto = await showAppDecisionSheet(
      context: context,
      action: action,
      title: '${action.label} Change Request',
      subtitle: action == DecisionAction.reject
          ? 'A rejection reason is mandatory.'
          : 'Approve this Seva assignment change request.',
    );
    if (dto == null || !context.mounted) return;
    final res = await ref
        .read(imControllerProvider.notifier)
        .decideChangeRequest(id, dto);
    if (!context.mounted) return;
    switch (res) {
      case ImSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Decision recorded: ${action.label}.')),
        );
      case ImError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }
}

// =============================================================================
// 4. SLOTS & CAPACITY
// =============================================================================

class _ImSlotsSection extends ConsumerWidget {
  const _ImSlotsSection({required this.state});

  final ImState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Seva Slots & Capacity', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: state.slots.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final slot = state.slots[index];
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
                        Text(
                          '${slot.name} (${slot.startTime} – ${slot.endTime} IST)',
                          style: textTheme.titleSmall,
                        ),
                        AppStatusChip(
                          label: slot.active ? 'Active' : 'Inactive',
                          tone: slot.active
                              ? AppStatusTone.success
                              : AppStatusTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Assigned: ${slot.assignedCount ?? 0} / Capacity: ${slot.capacity ?? '—'}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppSecondaryButton(
                      label: 'Edit Slot',
                      icon: Icons.edit_outlined,
                      expand: false,
                      onPressed: state.isMutating
                          ? null
                          : () => _showEditSlotSheet(
                                context: context,
                                slot: slot,
                              ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

Future<void> _showEditSlotSheet({
  required BuildContext context,
  required SevaSlot slot,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _EditSlotSheet(slot: slot),
  );
}

class _EditSlotSheet extends ConsumerStatefulWidget {
  const _EditSlotSheet({required this.slot});

  final SevaSlot slot;

  @override
  ConsumerState<_EditSlotSheet> createState() => _EditSlotSheetState();
}

class _EditSlotSheetState extends ConsumerState<_EditSlotSheet> {
  late final TextEditingController _capacityController;
  late bool _active;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _capacityController = TextEditingController(
      text: '${widget.slot.capacity ?? 0}',
    );
    _active = widget.slot.active;
  }

  @override
  void dispose() {
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSubmitting) return;
    final cap = int.tryParse(_capacityController.text.trim());
    if (cap == null || cap < 0) {
      setState(() => _error = 'Enter a valid capacity (0 or more).');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    final res = await ref.read(imControllerProvider.notifier).updateSlot(
          widget.slot.id,
          SevaSlotUpdateRequestDto(capacity: cap, active: _active),
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    switch (res) {
      case ImSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Slot updated.')),
        );
      case ImError(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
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
            Text('Edit ${widget.slot.name} Slot',
                style: context.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Capacity',
              isRequired: true,
              controller: _capacityController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              errorText: _error,
              enabled: !_isSubmitting,
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Slot Active'),
              value: _active,
              onChanged: _isSubmitting
                  ? null
                  : (v) => setState(() => _active = v),
            ),
            const SizedBox(height: AppSpacing.md),
            AppPrimaryButton(
              label: 'Save Slot',
              isLoading: _isSubmitting,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 5. SHORTAGES
// =============================================================================

class _ImShortagesSection extends StatelessWidget {
  const _ImShortagesSection({required this.state});

  final ImState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Unfilled Seva Shortages', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (state.shortages.isEmpty)
          const AppEmptyState(
            icon: Icons.check_circle_outline,
            title: 'All active slots filled',
            message: 'No vacant capacity detected for active slots.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.shortages.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final s = state.shortages[index];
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
                          Text(s.sevaName, style: textTheme.titleSmall),
                          AppStatusChip(
                            label: '${s.shortageCount} vacant',
                            tone: AppStatusTone.error,
                            icon: Icons.warning_amber_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${AppDateTimeUtils.formatDayAndShortDate(s.date)} • '
                        '${s.slot.name} (${s.slot.startTime}–${s.slot.endTime} IST)',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Assigned ${s.assignedCount} of ${s.requiredCount}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

// =============================================================================
// 6. IM APPOINTMENT [PROPOSED]
// =============================================================================

class _ImAppointmentSection extends StatelessWidget {
  const _ImAppointmentSection({required this.state});

  final ImState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final current = state.currentAppointment;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('IM Appointment [Proposed]', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Marked x-proposed in openapi.yaml (v0.2.0). Read-only view; '
          'appointment creation and termination authority are still TBD.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (current != null) ...[
          Card(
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
                      Text('Current IM: ${current.devoteeName}',
                          style: textTheme.titleSmall),
                      AppStatusChip(
                        label: current.status.label,
                        tone: AppStatusTone.success,
                        icon: Icons.verified_user_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Started: ${AppDateTimeUtils.formatDateTimeIst(current.startedAt)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text('Appointment History', style: textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        if (state.appointmentHistory.isEmpty)
          const AppEmptyState(
            icon: Icons.history_outlined,
            title: 'No appointment history',
            message: 'Historical IM appointments will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.appointmentHistory.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final appt = state.appointmentHistory[index];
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
                          Text(appt.devoteeName, style: textTheme.titleSmall),
                          AppStatusChip(
                            label: appt.status.label,
                            tone: appt.status == ImAppointmentStatus.active
                                ? AppStatusTone.success
                                : AppStatusTone.neutral,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'From: ${AppDateTimeUtils.formatDateTimeIst(appt.startedAt)}'
                        '${appt.endedAt != null ? '\nEnded: ${AppDateTimeUtils.formatDateTimeIst(appt.endedAt!)}' : ''}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

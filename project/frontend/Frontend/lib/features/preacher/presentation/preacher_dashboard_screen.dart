import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/models/decision_request.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/preacher_models.dart';
import 'preacher_controller.dart';

/// Preacher Dashboard: summary KPIs, deduplicated read-only monitoring scope
/// (assigned counselees + active centre residents), pending registrations,
/// `[Proposed]` preacher onboarding, and workflow approval requests.
class PreacherDashboardScreen extends ConsumerWidget {
  const PreacherDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(preacherControllerProvider);
    final controller = ref.read(preacherControllerProvider.notifier);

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
                _DashboardSummaryCard(dashboard: state.dashboard!),
                const SizedBox(height: AppSpacing.md),
              ],
              _PreacherSectionSelector(
                selected: state.section,
                onSelected: controller.selectSection,
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading && state.dashboard == null)
                const AppSkeletonList(
                  itemCount: 4,
                  itemHeight: 96,
                  semanticLabel: 'Loading preacher dashboard',
                )
              else if (state.errorMessage != null && state.dashboard == null)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else
                switch (state.section) {
                  PreacherSection.monitoring => _MonitoringSection(state: state),
                  PreacherSection.registrations =>
                    _RegistrationsSection(state: state),
                  PreacherSection.requests => _RequestsSection(state: state),
                },
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardSummaryCard extends StatelessWidget {
  const _DashboardSummaryCard({required this.dashboard});

  final PreacherDashboardData dashboard;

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
                  'Preacher Overview',
                  style: context.textTheme.titleMedium,
                ),
                const AppStatusChip(
                  label: 'Read-Only Monitoring',
                  tone: AppStatusTone.info,
                  icon: Icons.visibility_outlined,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _StatPill(
                  label: 'Counselees',
                  value: '${dashboard.counseleeCount}',
                  icon: Icons.supervisor_account_outlined,
                ),
                _StatPill(
                  label: 'Residents',
                  value: '${dashboard.centreResidentCount}',
                  icon: Icons.home_outlined,
                ),
                _StatPill(
                  label: 'Registrations',
                  value: '${dashboard.pendingRegistrationsCount}',
                  icon: Icons.how_to_reg_outlined,
                ),
                _StatPill(
                  label: 'Requests',
                  value: '${dashboard.pendingRequestsCount}',
                  icon: Icons.pending_actions_outlined,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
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

class _PreacherSectionSelector extends StatelessWidget {
  const _PreacherSectionSelector({
    required this.selected,
    required this.onSelected,
  });

  final PreacherSection selected;
  final ValueChanged<PreacherSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final section in PreacherSection.values)
          ChoiceChip(
            label: Text(section.label),
            selected: selected == section,
            onSelected: (_) => onSelected(section),
            avatar: Icon(
              switch (section) {
                PreacherSection.monitoring => Icons.groups_outlined,
                PreacherSection.registrations => Icons.how_to_reg_outlined,
                PreacherSection.requests => Icons.pending_actions_outlined,
              },
              size: 18,
            ),
          ),
      ],
    );
  }
}

// =============================================================================
// 1. DEDUPLICATED MONITORING SCOPE
// =============================================================================

class _MonitoringSection extends ConsumerWidget {
  const _MonitoringSection({required this.state});

  final PreacherState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(preacherControllerProvider.notifier);
    final list = state.deduplicatedDevotees;
    final counts = state.uniqueMonitoringCount;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final filter in MonitoringFilter.values)
              ChoiceChip(
                label: Text(filter.label),
                selected: state.monitoringFilter == filter,
                onSelected: (_) => controller.selectMonitoringFilter(filter),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Showing ${list.length} unique devotee(s)'
          '${counts.overlapCount > 0 ? ' (${counts.overlapCount} in both categories deduplicated)' : ''}. '
          'Access is strictly read-only — Sadhana entries, scores, and IM Seva '
          'allocations cannot be modified.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (list.isEmpty)
          const AppEmptyState(
            icon: Icons.groups_outlined,
            title: 'No devotees in this scope',
            message: 'Assigned counselees and active centre residents will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final item = list[index];
              final d = item.devotee;
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: () => _showDevoteeReadOnlySheet(context, item),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(d.fullName, style: textTheme.titleSmall),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${d.uniqueId}'
                                    '${d.centreName != null ? ' • ${d.centreName}' : ''}'
                                    '${d.groupName != null ? ' • ${d.groupName}' : ''}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (item.isCounselee)
                              const AppStatusChip(
                                label: 'Counselee',
                                tone: AppStatusTone.info,
                                icon: Icons.supervisor_account_outlined,
                              ),
                            if (item.isCentreResident)
                              const AppStatusChip(
                                label: 'Centre Resident',
                                tone: AppStatusTone.success,
                                icon: Icons.home_outlined,
                              ),
                            AppStatusChip(
                              label: d.residenceStatus.label,
                              tone: d.residenceStatus ==
                                      ResidenceStatus.temporarilyInactive
                                  ? AppStatusTone.warning
                                  : AppStatusTone.neutral,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

void _showDevoteeReadOnlySheet(BuildContext context, MonitoredDevotee item) {
  final d = item.devotee;
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.fullName, style: context.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Member ID: ${d.uniqueId}',
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (item.isCounselee)
                  const AppStatusChip(
                    label: 'Counselee',
                    tone: AppStatusTone.info,
                  ),
                if (item.isCentreResident)
                  const AppStatusChip(
                    label: 'Centre Resident',
                    tone: AppStatusTone.success,
                  ),
                AppStatusChip(
                  label: d.residenceStatus.label,
                  tone: AppStatusTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Centre: ${d.centreName ?? '—'}\nGroup: ${d.groupName ?? '—'}',
              style: context.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.semanticColors.infoContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(
                  'Read-only view. Detailed per-devotee Sadhana/Seva drill-down '
                  'and group promotion endpoints are not yet included in '
                  'openapi.yaml (v0.2.0).',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.semanticColors.onInfoContainer,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppSecondaryButton(
              label: 'Close',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}

// =============================================================================
// 2. PENDING REGISTRATIONS & [PROPOSED] PREACHER ONBOARDING
// =============================================================================

class _RegistrationsSection extends ConsumerWidget {
  const _RegistrationsSection({required this.state});

  final PreacherState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pending Devotee Registrations', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        if (state.pendingRegistrations.isEmpty)
          const AppEmptyState(
            icon: Icons.how_to_reg_outlined,
            title: 'No pending registrations',
            message: 'New devotee sign-ups for your centre will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.pendingRegistrations.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) => _RegistrationApprovalCard(
              item: state.pendingRegistrations[index],
              isMutating: state.isMutating,
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Preacher Onboarding [Proposed]',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Marked x-proposed in openapi.yaml (v0.2.0) — Option A approval workflow.',
          style: textTheme.bodySmall?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (state.pendingOnboarding.isEmpty)
          const AppEmptyState(
            icon: Icons.badge_outlined,
            title: 'No pending preacher onboarding',
            message: 'Self-registered preacher accounts awaiting approval appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.pendingOnboarding.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) => _RegistrationApprovalCard(
              item: state.pendingOnboarding[index],
              isMutating: state.isMutating,
            ),
          ),
      ],
    );
  }
}

class _RegistrationApprovalCard extends ConsumerWidget {
  const _RegistrationApprovalCard({
    required this.item,
    required this.isMutating,
  });

  final PreacherRegistrationItem item;
  final bool isMutating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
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
                Text(item.fullName, style: textTheme.titleSmall),
                AppStatusChip(
                  label: item.isPreacherOnboarding
                      ? 'Preacher [Proposed]'
                      : 'Devotee',
                  tone: AppStatusTone.warning,
                  icon: Icons.hourglass_top_outlined,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              item.email,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              'Centre: ${item.centreName ?? '—'} • '
              'Submitted: ${AppDateTimeUtils.formatDateTimeIst(item.submittedAt)}',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                AppPrimaryButton(
                  label: 'Approve',
                  icon: Icons.check,
                  expand: false,
                  onPressed: isMutating
                      ? null
                      : () => _handleDecision(
                            context: context,
                            ref: ref,
                            action: DecisionAction.approve,
                          ),
                ),
                Semantics(
                  button: true,
                  label: 'Reject ${item.fullName}',
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.error,
                      side: BorderSide(color: colorScheme.error),
                    ),
                    icon: const Icon(Icons.close, size: 20),
                    label: const Text('Reject'),
                    onPressed: isMutating
                        ? null
                        : () => _handleDecision(
                              context: context,
                              ref: ref,
                              action: DecisionAction.reject,
                            ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDecision({
    required BuildContext context,
    required WidgetRef ref,
    required DecisionAction action,
  }) async {
    final dto = await showAppDecisionSheet(
      context: context,
      action: action,
      title: '${action.label} Registration',
      subtitle:
          '${item.fullName} (${item.centreName ?? 'Centre'}). '
          '${action == DecisionAction.reject ? 'A reason is mandatory for rejections.' : 'This applicant will become Active.'}',
    );
    if (dto == null || !context.mounted) return;

    final controller = ref.read(preacherControllerProvider.notifier);
    final result = item.isPreacherOnboarding
        ? await controller.decideOnboarding(item.id, dto)
        : await controller.decideRegistration(item.id, dto);
    if (!context.mounted) return;

    switch (result) {
      case PreacherSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == DecisionAction.approve
                  ? 'Registration approved.'
                  : 'Registration rejected with reason.',
            ),
          ),
        );
      case PreacherError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }
}

// =============================================================================
// 3. PENDING PREACHER REQUESTS
// =============================================================================

class _RequestsSection extends ConsumerWidget {
  const _RequestsSection({required this.state});

  final PreacherState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pending Workflow Requests', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Decisions on requests requiring your authority (e.g. counsellor '
          'change, centre transfer approval stage). Rejections require a reason.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.pendingRequests.isEmpty)
          const AppEmptyState(
            icon: Icons.pending_actions_outlined,
            title: 'No pending requests',
            message: 'You are all caught up on approvals.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.pendingRequests.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final req = state.pendingRequests[index];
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
                            req.requesterName ?? 'Devotee',
                            style: textTheme.titleSmall,
                          ),
                          AppStatusChip(
                            label: req.readableType,
                            tone: AppStatusTone.info,
                            icon: Icons.swap_horiz_outlined,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Submitted: ${AppDateTimeUtils.formatDateTimeIst(req.createdAt)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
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
                                      req: req,
                                      action: DecisionAction.approve,
                                    ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Reject ${req.readableType} request',
                            child: OutlinedButton.icon(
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
                                        req: req,
                                        action: DecisionAction.reject,
                                      ),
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
    required PreacherRequestItem req,
    required DecisionAction action,
  }) async {
    final dto = await showAppDecisionSheet(
      context: context,
      action: action,
      title: '${action.label} ${req.readableType}',
      subtitle:
          'Requested by ${req.requesterName ?? 'Devotee'}. '
          '${action == DecisionAction.reject ? 'Provide a mandatory rejection reason.' : 'Confirm approval of this workflow request.'}',
    );
    if (dto == null || !context.mounted) return;

    final result = await ref
        .read(preacherControllerProvider.notifier)
        .decideRequest(req.id, dto);
    if (!context.mounted) return;

    switch (result) {
      case PreacherSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == DecisionAction.approve
                  ? 'Request approved.'
                  : 'Request rejected with reason.',
            ),
          ),
        );
      case PreacherError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }
}

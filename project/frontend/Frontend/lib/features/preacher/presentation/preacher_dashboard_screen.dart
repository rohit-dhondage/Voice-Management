import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/models/decision_request.dart';
import '../../../shared/widgets/widgets.dart';
import '../../centre_transfer/presentation/centre_transfer_pending_section.dart';
import '../../counsellor/presentation/counsellor_change_pending_section.dart';
import '../../groups/data/group_repository.dart';
import '../../sadhana/domain/sadhana_models.dart';
import '../../seva/domain/seva_models.dart';
import '../data/preacher_dtos.dart';
import '../domain/preacher_models.dart';
import 'preacher_controller.dart';

/// Preacher Dashboard (v0.4.0): summary KPIs, server-deduplicated monitoring
/// scope (`GET /preacher/devotees` with `relationship`, group & search filters),
/// account suspend/reactivate, direct residence-status updates, pending
/// registrations, flag-gated preacher onboarding, and workflow approvals.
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
                  PreacherSection.monitoring =>
                    _MonitoringSection(state: state),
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
    final accents = context.accentColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
        LayoutBuilder(
          builder: (context, constraints) {
            final stack = constraints.maxWidth < 300;
            final t1 = AppStatTile(
              label: 'Counselees',
              value: '${dashboard.counseleeCount}',
              icon: Icons.supervisor_account_outlined,
              accent: accents.blue,
            );
            final t2 = AppStatTile(
              label: 'Residents',
              value: '${dashboard.centreResidentCount}',
              icon: Icons.home_outlined,
              accent: accents.green,
            );
            final t3 = AppStatTile(
              label: 'Registrations',
              value: '${dashboard.pendingRegistrationsCount}',
              icon: Icons.how_to_reg_outlined,
              accent: accents.orange,
            );
            final t4 = AppStatTile(
              label: 'Requests',
              value: '${dashboard.pendingRequestsCount}',
              icon: Icons.pending_actions_outlined,
              accent: accents.purple,
            );

            if (stack) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  t1,
                  const SizedBox(height: AppSpacing.bentoGap),
                  t2,
                  const SizedBox(height: AppSpacing.bentoGap),
                  t3,
                  const SizedBox(height: AppSpacing.bentoGap),
                  t4,
                ],
              );
            }
            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: t1),
                    const SizedBox(width: AppSpacing.bentoGap),
                    Expanded(child: t2),
                  ],
                ),
                const SizedBox(height: AppSpacing.bentoGap),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: t3),
                    const SizedBox(width: AppSpacing.bentoGap),
                    Expanded(child: t4),
                  ],
                ),
              ],
            );
          },
        ),
      ],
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
// 1. DEDUPLICATED MONITORING SCOPE (`GET /preacher/devotees`)
// =============================================================================

class _MonitoringSection extends ConsumerStatefulWidget {
  const _MonitoringSection({required this.state});

  final PreacherState state;

  @override
  ConsumerState<_MonitoringSection> createState() => _MonitoringSectionState();
}

class _MonitoringSectionState extends ConsumerState<_MonitoringSection> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(preacherControllerProvider.notifier);
    final groupsAsync = ref.watch(groupsListProvider);
    final state = widget.state;
    final list = state.devotees;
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
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by name or Member ID',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                      controller.setSearchQuery('');
                    },
                  ),
            isDense: true,
          ),
          onChanged: (value) {
            setState(() {});
            controller.setSearchQuery(value);
          },
        ),
        groupsAsync.when(
          data: (groups) => groups.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      FilterChip(
                        label: const Text('All groups'),
                        selected: state.selectedGroupId == null,
                        onSelected: (_) => controller.selectGroupFilter(null),
                      ),
                      for (final g in groups)
                        FilterChip(
                          label: Text(g.name),
                          selected: state.selectedGroupId == g.id,
                          onSelected: (_) => controller.selectGroupFilter(
                            state.selectedGroupId == g.id ? null : g.id,
                          ),
                        ),
                    ],
                  ),
                ),
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Showing ${list.length} unique devotee(s)'
          '${state.overlapCount > 0 ? ' (${state.overlapCount} in both categories deduplicated)' : ''}. '
          'Sadhana entries, scores, and IM Seva allocations are strictly read-only.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.isLoadingDevotees)
          const AppSkeletonList(
            itemCount: 3,
            itemHeight: 84,
            semanticLabel: 'Loading devotees',
          )
        else if (list.isEmpty)
          const AppEmptyState(
            icon: Icons.groups_outlined,
            title: 'No devotees in this scope',
            message:
                'Assigned counselees and active centre residents will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final item = list[index];
              final groupAccent = item.groupName != null
                  ? context.accentColors.forGroup(item.groupName!)
                  : null;
              return AppBentoCard(
                radius: AppRadius.cardSm,
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () => _showDevoteeActionSheet(
                  context: context,
                  ref: ref,
                  item: item,
                  isMutating: state.isMutating,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.fullName, style: textTheme.titleSmall),
                              const SizedBox(height: 2),
                              Text(
                                '${item.uniqueId} • ${item.centreName}',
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
                        if (item.groupName != null && groupAccent != null)
                          AppBadge(label: item.groupName!, accent: groupAccent),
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
                          label: item.residenceStatus.label,
                          tone: item.residenceStatus ==
                                  ResidenceStatus.temporarilyInactive
                              ? AppStatusTone.warning
                              : AppStatusTone.neutral,
                        ),
                        if (item.isSuspended)
                          const AppStatusChip(
                            label: 'Suspended',
                            tone: AppStatusTone.error,
                            icon: Icons.block_outlined,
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

void _showDevoteeActionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required MonitoredDevoteeItem item,
  required bool isMutating,
}) {
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(item.fullName, style: sheetContext.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Member ID: ${item.uniqueId}',
              style: sheetContext.textTheme.bodyMedium?.copyWith(
                color: sheetContext.colorScheme.onSurfaceVariant,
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
                  label: item.residenceStatus.label,
                  tone: AppStatusTone.neutral,
                ),
                if (item.isSuspended)
                  const AppStatusChip(
                    label: 'Suspended',
                    tone: AppStatusTone.error,
                    icon: Icons.block_outlined,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Centre: ${item.centreName}\nGroup: ${item.groupName ?? '—'}',
              style: sheetContext.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            DecoratedBox(
              decoration: BoxDecoration(
                color: sheetContext.semanticColors.infoContainer,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(
                  'Read-only monitoring: Sadhana entries/scores, Seva '
                  'completion verification, and IM allocations cannot be '
                  'modified here.',
                  style: sheetContext.textTheme.bodySmall?.copyWith(
                    color: sheetContext.semanticColors.onInfoContainer,
                  ),
                ),
              ),
            ),
            if (FeatureFlags.preacherDevoteeDrillDown) ...[
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(
                label: 'View Sadhana History (Read-Only)',
                icon: Icons.self_improvement_outlined,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _showDevoteeSadhanaSheet(
                    context: context,
                    ref: ref,
                    item: item,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              AppSecondaryButton(
                label: 'View Seva History (Read-Only)',
                icon: Icons.volunteer_activism_outlined,
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  _showDevoteeSevaSheet(
                    context: context,
                    ref: ref,
                    item: item,
                  );
                },
              ),
            ],
            if (FeatureFlags.preacherGroupPromotion && item.isCounselee) ...[
              const SizedBox(height: AppSpacing.xs),
              AppSecondaryButton(
                label: 'Promote Group',
                icon: Icons.upgrade_outlined,
                onPressed: isMutating
                    ? null
                    : () {
                        Navigator.of(sheetContext).pop();
                        _showPromoteGroupSheet(
                          context: context,
                          ref: ref,
                          item: item,
                        );
                      },
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            AppSecondaryButton(
              label: 'Update Residence Status',
              icon: Icons.home_work_outlined,
              onPressed: isMutating
                  ? null
                  : () async {
                      Navigator.of(sheetContext).pop();
                      await _showResidenceStatusDialog(
                        context: context,
                        ref: ref,
                        item: item,
                      );
                    },
            ),
            const SizedBox(height: AppSpacing.xs),
            if (item.isSuspended)
              AppPrimaryButton(
                label: 'Reactivate Account',
                icon: Icons.check_circle_outline,
                onPressed: isMutating
                    ? null
                    : () async {
                        Navigator.of(sheetContext).pop();
                        final confirmed = await showAppConfirmationDialog(
                          context: context,
                          title: 'Reactivate Account',
                          message:
                              'Restore active access for ${item.fullName} (${item.uniqueId})?',
                          confirmLabel: 'Reactivate',
                        );
                        if (!confirmed || !context.mounted) return;
                        final res = await ref
                            .read(preacherControllerProvider.notifier)
                            .reactivateDevotee(item.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              switch (res) {
                                PreacherSuccess() =>
                                  '${item.fullName} reactivated.',
                                PreacherError(:final failure) => failure.message,
                              },
                            ),
                          ),
                        );
                      },
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: sheetContext.colorScheme.error,
                  side: BorderSide(color: sheetContext.colorScheme.error),
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.block_outlined),
                label: const Text('Suspend Account'),
                onPressed: isMutating
                    ? null
                    : () async {
                        Navigator.of(sheetContext).pop();
                        final dto = await showAppDecisionSheet(
                          context: context,
                          action: DecisionAction.reject,
                          title: 'Suspend Account',
                          subtitle:
                              'Suspending ${item.fullName} (${item.uniqueId}) blocks access until reactivated. A reason is mandatory.',
                          confirmLabel: 'Confirm Suspend',
                        );
                        if (dto == null || !context.mounted) return;
                        final reason = dto.reason?.trim() ?? '';
                        final res = await ref
                            .read(preacherControllerProvider.notifier)
                            .suspendDevotee(
                              item.id,
                              SuspendDevoteeRequestDto(reason: reason),
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              switch (res) {
                                PreacherSuccess() =>
                                  '${item.fullName} suspended.',
                                PreacherError(:final failure) => failure.message,
                              },
                            ),
                          ),
                        );
                      },
              ),
            const SizedBox(height: AppSpacing.xs),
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

Future<void> _showResidenceStatusDialog({
  required BuildContext context,
  required WidgetRef ref,
  required MonitoredDevoteeItem item,
}) async {
  var selected = item.residenceStatus;
  final reasonController = TextEditingController();

  final submitted = await showModalBottomSheet<DirectResidenceStatusRequestDto>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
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
                  'Update Residence Status',
                  style: ctx.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${item.fullName} (${item.uniqueId})',
                  style: ctx.textTheme.bodyMedium?.copyWith(
                    color: ctx.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final status in ResidenceStatus.values)
                      ChoiceChip(
                        label: Text(status.label),
                        selected: selected == status,
                        onSelected: (_) =>
                            setModalState(() => selected = status),
                      ),
                  ],
                ),
                if (selected == ResidenceStatus.nonResident) ...[
                  const SizedBox(height: AppSpacing.sm),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: ctx.semanticColors.warningContainer,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(
                        children: [
                          Icon(
                            Icons.warning_amber_outlined,
                            color: ctx.semanticColors.onWarningContainer,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Setting Non-resident automatically releases all '
                              'future booked Sevas for this devotee.',
                              style: ctx.textTheme.bodySmall?.copyWith(
                                color: ctx.semanticColors.onWarningContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Reason (Optional)',
                  controller: reasonController,
                  maxLength: 500,
                  maxLines: 3,
                  minLines: 2,
                  hintText: 'Optional note for this status update',
                ),
                const SizedBox(height: AppSpacing.md),
                AppPrimaryButton(
                  label: 'Save Status',
                  onPressed: () {
                    Navigator.of(ctx).pop(
                      DirectResidenceStatusRequestDto(
                        residenceStatus: selected,
                        reason: reasonController.text.trim(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.xs),
                AppSecondaryButton(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  reasonController.dispose();

  if (submitted == null || !context.mounted) return;
  final res = await ref
      .read(preacherControllerProvider.notifier)
      .updateResidenceStatus(item.id, submitted);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        switch (res) {
          PreacherSuccess() => submitted.residenceStatus ==
                  ResidenceStatus.nonResident
              ? 'Residence updated to Non-resident. Future Sevas released.'
              : 'Residence status updated to ${submitted.residenceStatus.label}.',
          PreacherError(:final failure) => failure.message,
        },
      ),
    ),
  );
}

// =============================================================================
// 2. PENDING REGISTRATIONS & FLAG-GATED PREACHER ONBOARDING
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
        if (FeatureFlags.preacherOnboarding) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Preacher Onboarding [Proposed]',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Gated behind FeatureFlags.preacherOnboarding — Option A approval workflow.',
            style: textTheme.bodySmall?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (state.pendingOnboarding.isEmpty)
            const AppEmptyState(
              icon: Icons.badge_outlined,
              title: 'No pending preacher onboarding',
              message:
                  'Self-registered preacher accounts awaiting approval appear here.',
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
    return AppBentoCard(
      radius: AppRadius.cardSm,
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
          'change, residence status, centre transfer stage). Rejections require a reason.',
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
              return AppBentoCard(
                radius: AppRadius.cardSm,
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
              );
            },
          ),
        const CentreTransferPendingSection(),
        const CounsellorChangePendingSection(),
        if (FeatureFlags.preacherResidenceStatusQueue) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Residence Status Change Requests',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Only the devotee’s current assigned counsellor can approve or '
            'reject. Rejections require a reason.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (state.pendingResidenceRequests.isEmpty)
            const AppEmptyState(
              icon: Icons.home_work_outlined,
              title: 'No residence status requests',
              message: 'Pending residence-status changes appear here.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.pendingResidenceRequests.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = state.pendingResidenceRequests[index];
                return AppBentoCard(
                  radius: AppRadius.cardSm,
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
                            '${item.previousStatus.label} → ${item.requestedStatus.label}',
                            style: textTheme.titleSmall,
                          ),
                          const AppStatusChip(
                            label: 'Pending',
                            tone: AppStatusTone.warning,
                            icon: Icons.hourglass_top_outlined,
                          ),
                        ],
                      ),
                      if (item.reason != null && item.reason!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          item.reason!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Submitted: ${AppDateTimeUtils.formatDateTimeIst(item.createdAt)}',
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
                                : () => _decideResidence(
                                      context: context,
                                      ref: ref,
                                      item: item,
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
                                : () => _decideResidence(
                                      context: context,
                                      ref: ref,
                                      item: item,
                                      action: DecisionAction.reject,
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

  Future<void> _decideResidence({
    required BuildContext context,
    required WidgetRef ref,
    required ResidenceStatusChangeItem item,
    required DecisionAction action,
  }) async {
    final dto = await showAppDecisionSheet(
      context: context,
      action: action,
      title: '${action.label} Residence Change',
      subtitle:
          '${item.previousStatus.label} → ${item.requestedStatus.label}. '
          '${action == DecisionAction.reject ? 'A reason is mandatory.' : 'Confirm this residence status change.'}',
    );
    if (dto == null || !context.mounted) return;
    final res = await ref
        .read(preacherControllerProvider.notifier)
        .decideResidenceStatusRequest(item.id, dto);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          switch (res) {
            PreacherSuccess() => action == DecisionAction.approve
                ? 'Residence status request approved.'
                : 'Residence status request rejected.',
            PreacherError(:final failure) => failure.message,
          },
        ),
      ),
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

void _showDevoteeSadhanaSheet({
  required BuildContext context,
  required WidgetRef ref,
  required MonitoredDevoteeItem item,
}) {
  final future = ref
      .read(preacherControllerProvider.notifier)
      .fetchDevoteeSadhanaHistory(item.id);
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${item.fullName} — Sadhana',
              style: sheetContext.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Read-only weekly history (SRS 3.2)',
              style: sheetContext.textTheme.bodySmall?.copyWith(
                color: sheetContext.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FutureBuilder<PreacherResult<List<SadhanaWeek>>>(
              future: future,
              builder: (ctx, snap) {
                if (!snap.hasData) {
                  return const AppSkeletonList(
                    itemCount: 2,
                    itemHeight: 72,
                    semanticLabel: 'Loading devotee Sadhana history',
                  );
                }
                final res = snap.data!;
                if (res is PreacherError<List<SadhanaWeek>>) {
                  return AppErrorState(
                    message: res.failure.message,
                    isOffline: res.failure.isOffline,
                    onRetry: () => Navigator.of(sheetContext).pop(),
                  );
                }
                final weeks = (res as PreacherSuccess<List<SadhanaWeek>>).value;
                if (weeks.isEmpty) {
                  return const AppEmptyState(
                    icon: Icons.self_improvement_outlined,
                    title: 'No Sadhana history yet',
                    message: 'No weekly Sadhana records found for this devotee.',
                  );
                }
                return Column(
                  children: [
                    for (final w in weeks) ...[
                      AppBentoCard(
                        radius: AppRadius.cardSm,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${AppDateTimeUtils.formatDateShort(w.weekStartDate)} – ${AppDateTimeUtils.formatDateShort(w.weekEndDate)}',
                                    style: ctx.textTheme.titleSmall,
                                  ),
                                  Text(
                                    '${w.entries.length} day(s) • ${w.locked ? 'Locked' : 'Open'}',
                                    style: ctx.textTheme.bodySmall?.copyWith(
                                      color: ctx.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              w.finalWeeklyPercentage != null
                                  ? '${w.finalWeeklyPercentage!.toStringAsFixed(2)}%'
                                  : w.weeklyTotalScore.toStringAsFixed(2),
                              style: ctx.textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                );
              },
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

void _showDevoteeSevaSheet({
  required BuildContext context,
  required WidgetRef ref,
  required MonitoredDevoteeItem item,
}) {
  final future = ref
      .read(preacherControllerProvider.notifier)
      .fetchDevoteeSevaHistory(item.id);
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${item.fullName} — Seva',
              style: sheetContext.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Read-only Seva assignments (IM holds verification authority)',
              style: sheetContext.textTheme.bodySmall?.copyWith(
                color: sheetContext.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FutureBuilder<PreacherResult<List<SevaAssignmentData>>>(
              future: future,
              builder: (ctx, snap) {
                if (!snap.hasData) {
                  return const AppSkeletonList(
                    itemCount: 2,
                    itemHeight: 72,
                    semanticLabel: 'Loading devotee Seva history',
                  );
                }
                final res = snap.data!;
                if (res is PreacherError<List<SevaAssignmentData>>) {
                  return AppErrorState(
                    message: res.failure.message,
                    isOffline: res.failure.isOffline,
                    onRetry: () => Navigator.of(sheetContext).pop(),
                  );
                }
                final items =
                    (res as PreacherSuccess<List<SevaAssignmentData>>).value;
                if (items.isEmpty) {
                  return const AppEmptyState(
                    icon: Icons.volunteer_activism_outlined,
                    title: 'No Seva assignments yet',
                    message: 'No Seva history found for this devotee.',
                  );
                }
                return Column(
                  children: [
                    for (final a in items) ...[
                      AppBentoCard(
                        radius: AppRadius.cardSm,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.sevaName, style: ctx.textTheme.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              AppDateTimeUtils.formatDateShort(a.assignmentDate),
                              style: ctx.textTheme.bodySmall?.copyWith(
                                color: ctx.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            AppStatusChip(
                              label: a.status.label,
                              tone: a.status.isRejected
                                  ? AppStatusTone.error
                                  : (a.status.isVerified
                                      ? AppStatusTone.success
                                      : AppStatusTone.info),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ],
                );
              },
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

Future<void> _showPromoteGroupSheet({
  required BuildContext context,
  required WidgetRef ref,
  required MonitoredDevoteeItem item,
}) async {
  final groups = await ref.read(groupsListProvider.future);
  if (!context.mounted) return;
  if (groups.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No Sadhana groups available.')),
    );
    return;
  }

  String selectedGroupId = groups
      .firstWhere(
        (g) => g.name.toLowerCase() != (item.groupName ?? '').toLowerCase(),
        orElse: () => groups.first,
      )
      .id;
  final reasonController = TextEditingController();

  final submitted = await showModalBottomSheet<GroupPromotionRequestDto>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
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
                Text('Promote Group', style: ctx.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${item.fullName} (current: ${item.groupName ?? '—'}). '
                  'Historical scores remain preserved under previous group rules.',
                  style: ctx.textTheme.bodySmall?.copyWith(
                    color: ctx.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final g in groups)
                      ChoiceChip(
                        label: Text(g.name),
                        selected: selectedGroupId == g.id,
                        onSelected: (_) =>
                            setModalState(() => selectedGroupId = g.id),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Reason (Optional)',
                  controller: reasonController,
                  maxLength: 500,
                  maxLines: 2,
                  hintText: 'Optional note for group promotion',
                ),
                const SizedBox(height: AppSpacing.md),
                AppPrimaryButton(
                  label: 'Confirm Promotion',
                  onPressed: () => Navigator.of(ctx).pop(
                    GroupPromotionRequestDto(
                      targetGroupId: selectedGroupId,
                      reason: reasonController.text.trim(),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppSecondaryButton(
                  label: 'Cancel',
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  reasonController.dispose();
  if (submitted == null || !context.mounted) return;

  final res = await ref
      .read(preacherControllerProvider.notifier)
      .promoteCounselee(item.id, submitted);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        switch (res) {
          PreacherSuccess(:final value) =>
            'Promoted ${item.fullName} to ${value.group?.name ?? 'new group'}.',
          PreacherError(:final failure) => failure.message,
        },
      ),
    ),
  );
}

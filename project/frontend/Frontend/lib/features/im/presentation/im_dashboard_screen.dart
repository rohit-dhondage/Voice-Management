import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/server_clock.dart';
import '../../../shared/models/decision_request.dart';
import '../../../shared/widgets/widgets.dart';
import '../../seva/domain/seva_models.dart';
import '../data/im_dtos.dart';
import '../domain/im_models.dart';
import 'im_controller.dart';

/// IM Seva Management Dashboard matching `openapi.yaml` (v0.4.0).
///
/// Covers:
/// - `ImDashboardData` summary (`totalBookingsCount`, `pendingReplacementsCount`,
///   `pendingCompletionsCount`, `activeShortagesCount`)
/// - Completion verification (mandatory non-empty reject reason; 7 statuses;
///   only `VERIFIED` / `LATE_VERIFIED` count officially)
/// - Shortages monitor
/// - Catalogue capacity editor (`PATCH /im/seva/catalogue/{id}` — future dates
///   only, new capacity >= already assigned)
/// - Direct assignment with optional frequency-limit override + mandatory
///   `overrideReason`, plus `RELEASED` status display & release action
/// - `POST /im/appointments/resign` (devotee-only, never preacher; one IM per
///   centre; new IM keeps already-booked Sevas and cannot book new ones)
/// - All `x-proposed` views strictly gated behind [FeatureFlags]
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
                  ImSection.completions => _ImCompletionsSection(state: state),
                  ImSection.shortages => _ImShortagesSection(state: state),
                  ImSection.catalogue => _ImCatalogueSection(state: state),
                  ImSection.assign => _ImAssignSection(state: state),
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
    final accents = context.accentColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('IM Seva Management', style: context.textTheme.titleMedium),
            const AppStatusChip(
              label: 'Active IM • Seva Exempt',
              tone: AppStatusTone.warning,
              icon: Icons.verified_user_outlined,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final stack = constraints.maxWidth < 300;
            final t1 = AppStatTile(
              label: 'Total Bookings',
              value: '${dashboard.totalBookingsCount}',
              icon: Icons.event_available_outlined,
              accent: accents.green,
            );
            final t2 = AppStatTile(
              label: 'Replacements',
              value: '${dashboard.pendingReplacementsCount}',
              icon: Icons.swap_horiz_outlined,
              accent: accents.purple,
            );
            final t3 = AppStatTile(
              label: 'Verify Queue',
              value: '${dashboard.pendingCompletionsCount}',
              icon: Icons.task_alt_outlined,
              accent: accents.blue,
            );
            final t4 = AppStatTile(
              label: 'Shortages',
              value: '${dashboard.activeShortagesCount}',
              icon: Icons.warning_amber_outlined,
              accent: accents.pink,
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

class _ImCompletionsSection extends ConsumerWidget {
  const _ImCompletionsSection({required this.state});

  final ImState state;

  Future<void> _decide(
    BuildContext context,
    WidgetRef ref,
    SevaCompletion completion,
    DecisionAction action,
  ) async {
    final decision = await showAppDecisionSheet(
      context: context,
      action: action,
      title: action == DecisionAction.approve
          ? 'Verify Completion Report'
          : 'Reject Completion Report',
      subtitle:
          'Reported ${AppDateTimeUtils.formatDateTimeIst(completion.reportedAt)}.',
      confirmLabel:
          action == DecisionAction.approve ? 'Verify' : 'Reject Report',
      reasonHint: 'Explain why this completion report is rejected.',
    );
    if (decision == null || !context.mounted) return;

    final result = await ref
        .read(imControllerProvider.notifier)
        .decideCompletion(completion.id, decision);
    if (!context.mounted) return;
    switch (result) {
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.completions.isEmpty) {
      return const AppEmptyState(
        icon: Icons.task_alt_outlined,
        title: 'No completion reports',
        message: 'Seva completion reports awaiting verification appear here.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pending Completion Reports',
          style: context.textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Only VERIFIED and LATE_VERIFIED count officially. Rejecting requires a non-empty reason.',
          style: context.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: state.completions.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final c = state.completions[index];
            final isAwaiting = c.verificationStatus ==
                    SevaVerificationStatus.awaitingVerification ||
                c.verificationStatus ==
                    SevaVerificationStatus.lateAwaitingVerification;
            final tone = switch (c.verificationStatus) {
              SevaVerificationStatus.verified ||
              SevaVerificationStatus.lateVerified =>
                AppStatusTone.success,
              SevaVerificationStatus.rejected ||
              SevaVerificationStatus.lateRejected =>
                AppStatusTone.error,
              SevaVerificationStatus.awaitingVerification ||
              SevaVerificationStatus.lateAwaitingVerification =>
                AppStatusTone.warning,
              SevaVerificationStatus.notReported => AppStatusTone.neutral,
            };

            return AppBentoCard(
              radius: AppRadius.cardSm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      Text(
                        AppDateTimeUtils.formatDateTimeIst(c.reportedAt),
                        style: context.textTheme.bodySmall,
                      ),
                      AppStatusChip(
                        label: c.verificationStatus.label,
                        tone: tone,
                        icon: Icons.fact_check_outlined,
                      ),
                    ],
                  ),
                  if (c.remarks != null && c.remarks!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(c.remarks!, style: context.textTheme.bodyMedium),
                  ],
                  if (c.rejectionReason != null &&
                      c.rejectionReason!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Rejection reason: ${c.rejectionReason!}',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: context.colorScheme.error,
                      ),
                    ),
                  ],
                  if (isAwaiting) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        AppPrimaryButton(
                          label: 'Verify',
                          icon: Icons.check_circle_outline,
                          onPressed: state.isMutating
                              ? null
                              : () => _decide(
                                    context,
                                    ref,
                                    c,
                                    DecisionAction.approve,
                                  ),
                        ),
                        AppSecondaryButton(
                          label: 'Reject',
                          icon: Icons.cancel_outlined,
                          onPressed: state.isMutating
                              ? null
                              : () => _decide(
                                    context,
                                    ref,
                                    c,
                                    DecisionAction.reject,
                                  ),
                        ),
                      ],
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

class _ImShortagesSection extends StatelessWidget {
  const _ImShortagesSection({required this.state});

  final ImState state;

  @override
  Widget build(BuildContext context) {
    if (state.shortages.isEmpty) {
      return const AppEmptyState(
        icon: Icons.check_circle_outline,
        title: 'No shortages',
        message: 'All Seva capacity requirements are currently filled.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Unfilled Seva Shortages', style: context.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: state.shortages.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final item = state.shortages[index];
            return AppBentoCard(
              radius: AppRadius.cardSm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xxs,
                    children: [
                      Text(item.sevaName, style: context.textTheme.titleMedium),
                      AppStatusChip(
                        label: '${item.shortageCount} short',
                        tone: AppStatusTone.error,
                        icon: Icons.warning_amber_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '${AppDateTimeUtils.formatDateFriendly(item.date)} • '
                    '${item.assignedCount} of ${item.requiredCount} assigned',
                    style: context.textTheme.bodySmall,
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

class _ImCatalogueSection extends ConsumerWidget {
  const _ImCatalogueSection({required this.state});

  final ImState state;

  Future<void> _editCapacity(
    BuildContext context,
    WidgetRef ref,
    SevaCatalogueItem item,
  ) async {
    final controller =
        TextEditingController(text: '${item.capacityPerDay}');
    final formKey = GlobalKey<FormState>();

    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Update Capacity • ${item.name}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Applies to future dates only. New capacity must be at least the number already assigned.',
                style: dialogContext.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: controller,
                label: 'Daily Capacity',
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: (val) {
                  final parsed = int.tryParse(val?.trim() ?? '');
                  if (parsed == null || parsed < 1) {
                    return 'Enter a valid capacity (minimum 1).';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    final newCap = int.tryParse(controller.text.trim());
    controller.dispose();
    if (confirmed != true || newCap == null || !context.mounted) return;

    final res = await ref
        .read(imControllerProvider.notifier)
        .updateCapacity(item.id, newCap);
    if (!context.mounted) return;
    switch (res) {
      case ImSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Updated ${item.name} capacity to $newCap.')),
        );
      case ImError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              'Seva Capacity (Future Dates)',
              style: context.textTheme.titleMedium,
            ),
            if (FeatureFlags.imCustomSeva)
              AppSecondaryButton(
                label: 'New Custom Seva',
                icon: Icons.add_outlined,
                expand: false,
                onPressed: state.isMutating
                    ? null
                    : () => _createCustomSeva(context, ref),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Applies to future dates only. Cannot drop below already-assigned count.',
          style: context.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: state.catalogue.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final item = state.catalogue[index];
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
                      Text(item.name, style: context.textTheme.titleMedium),
                      AppStatusChip(
                        label: '${item.capacityPerDay}/day',
                        tone: AppStatusTone.info,
                        icon: Icons.groups_outlined,
                      ),
                    ],
                  ),
                  if (item.frequencyLimit != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Centre limit: max ${item.frequencyLimit!.maxDaysPerWeek} days/week',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpacing.xs,
                    children: [
                      if (FeatureFlags.imCustomSeva && item.isCustom)
                        TextButton.icon(
                          onPressed: state.isMutating
                              ? null
                              : () => _editCustomSeva(context, ref, item),
                          icon: const Icon(Icons.settings_outlined, size: 18),
                          label: const Text('Edit / Close'),
                        ),
                      TextButton.icon(
                        onPressed: state.isMutating
                            ? null
                            : () => _editCapacity(context, ref, item),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit Capacity'),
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

  Future<void> _createCustomSeva(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final capController = TextEditingController(text: '1');
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Create Custom Seva'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(controller: nameController, label: 'Seva Name'),
            const SizedBox(height: AppSpacing.xs),
            AppTextField(
              controller: capController,
              label: 'Daily Capacity',
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    final name = nameController.text.trim();
    final cap = int.tryParse(capController.text.trim()) ?? 1;
    nameController.dispose();
    capController.dispose();
    if (saved != true || name.isEmpty || !context.mounted) return;
    final nowUtc = ref.read(serverClockProvider).nowUtc();
    final ist = AppDateTimeUtils.toIstWallClock(nowUtc);
    final tomorrow = DateTime(ist.year, ist.month, ist.day + 1);
    final res = await ref.read(imControllerProvider.notifier).createCustomSeva(
          CustomSevaCreateRequestDto(
            name: name,
            dates: <DateTime>[tomorrow],
            capacity: cap < 1 ? 1 : cap,
          ),
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          switch (res) {
            ImSuccess() => 'Custom Seva "$name" created.',
            ImError(:final failure) => failure.message,
          },
        ),
      ),
    );
  }

  Future<void> _editCustomSeva(
    BuildContext context,
    WidgetRef ref,
    SevaCatalogueItem item,
  ) async {
    final nameController = TextEditingController(text: item.name);
    var isActive = item.active;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Edit Custom Seva'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(controller: nameController, label: 'Seva Name'),
              const SizedBox(height: AppSpacing.xs),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: isActive,
                onChanged: (v) => setStateDialog(() => isActive = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final name = nameController.text.trim();
    nameController.dispose();
    if (saved != true || !context.mounted) return;
    final res = await ref.read(imControllerProvider.notifier).updateCustomSeva(
          item.id,
          CustomSevaUpdateRequestDto(
            name: name.isEmpty ? null : name,
            active: isActive,
          ),
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          switch (res) {
            ImSuccess() => isActive
                ? 'Custom Seva updated.'
                : 'Custom Seva closed.',
            ImError(:final failure) => failure.message,
          },
        ),
      ),
    );
  }
}

class _ImAssignSection extends ConsumerStatefulWidget {
  const _ImAssignSection({required this.state});

  final ImState state;

  @override
  ConsumerState<_ImAssignSection> createState() => _ImAssignSectionState();
}

class _ImAssignSectionState extends ConsumerState<_ImAssignSection> {
  final TextEditingController _devoteeIdController =
      TextEditingController(text: 'u-dev-1');
  final TextEditingController _overrideReasonController =
      TextEditingController();
  String? _selectedSevaId;
  bool _overrideFrequencyLimit = false;
  String? _error;

  @override
  void dispose() {
    _devoteeIdController.dispose();
    _overrideReasonController.dispose();
    super.dispose();
  }

  Future<void> _assign() async {
    final sevaId = _selectedSevaId ?? widget.state.catalogue.firstOrNull?.id;
    final devoteeId = _devoteeIdController.text.trim();
    if (sevaId == null || devoteeId.isEmpty) {
      setState(() => _error = 'Select a Seva and enter a devotee ID.');
      return;
    }
    if (_overrideFrequencyLimit &&
        _overrideReasonController.text.trim().isEmpty) {
      setState(
        () => _error =
            'Override reason is mandatory when overriding frequency limit.',
      );
      return;
    }
    setState(() => _error = null);

    final nowUtc = ref.read(serverClockProvider).nowUtc();
    final ist = AppDateTimeUtils.toIstWallClock(nowUtc);
    final tomorrow = DateTime(ist.year, ist.month, ist.day + 1);

    final res = await ref.read(imControllerProvider.notifier).createAssignment(
          SevaAssignmentCreateRequestDto(
            devoteeId: devoteeId,
            sevaId: sevaId,
            assignmentDate: tomorrow,
            overrideFrequencyLimit: _overrideFrequencyLimit,
            overrideReason: _overrideFrequencyLimit
                ? _overrideReasonController.text.trim()
                : null,
          ),
        );
    if (!mounted) return;
    switch (res) {
      case ImSuccess():
        _overrideReasonController.clear();
        setState(() => _overrideFrequencyLimit = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seva assignment created.')),
        );
      case ImError(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogue = widget.state.catalogue;
    final selectedSeva = _selectedSevaId ?? catalogue.firstOrNull?.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppBentoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Assign Devotee to Seva', style: context.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              if (catalogue.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: selectedSeva,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Seva'),
                  items: [
                    for (final c in catalogue)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setState(() => _selectedSevaId = v),
                ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: _devoteeIdController,
                label: 'Devotee ID',
                hintText: 'e.g. u-dev-1',
              ),
              const SizedBox(height: AppSpacing.xs),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Override frequency limit'),
                subtitle: const Text('Requires a mandatory audit reason.'),
                value: _overrideFrequencyLimit,
                onChanged: (v) => setState(() => _overrideFrequencyLimit = v),
              ),
              if (_overrideFrequencyLimit) ...[
                const SizedBox(height: AppSpacing.xs),
                AppTextField(
                  controller: _overrideReasonController,
                  label: 'Override Reason',
                  isRequired: true,
                  maxLines: 2,
                  maxLength: 500,
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _error!,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                label: 'Assign Seva',
                icon: Icons.person_add_alt_1_outlined,
                isLoading: widget.state.isMutating,
                onPressed: _assign,
              ),
            ],
          ),
        ),
        if (FeatureFlags.imDevoteeLookup &&
            widget.state.devotees.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text('Centre Devotees Lookup', style: context.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          for (final dev in widget.state.devotees) ...[
            AppBentoCard(
              radius: AppRadius.cardSm,
              onTap: () =>
                  setState(() => _devoteeIdController.text = dev.id),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dev.fullName, style: context.textTheme.titleSmall),
                      Text(
                        '${dev.uniqueId} • ${dev.groupName} • ${dev.weeklyVerified}/${dev.weeklyRequired} verified',
                        style: context.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  if (dev.onBreak)
                    TextButton.icon(
                      onPressed: widget.state.isMutating
                          ? null
                          : () async {
                              final res = await ref
                                  .read(imControllerProvider.notifier)
                                  .endDevoteeBreak(dev.id);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    switch (res) {
                                      ImSuccess() =>
                                        'Ended On Break for ${dev.fullName}.',
                                      ImError(:final failure) =>
                                        failure.message,
                                    },
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.play_arrow_outlined, size: 18),
                      label: const Text('End Break'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
        if (widget.state.assignments.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text('Recent Assignments', style: context.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.state.assignments.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final a = widget.state.assignments[index];
              final isReleased = a.status == SevaAssignmentDataStatus.released;
              return AppBentoCard(
                radius: AppRadius.cardSm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        Text(a.sevaName, style: context.textTheme.titleMedium),
                        AppStatusChip(
                          label: a.status.label,
                          tone: isReleased
                              ? AppStatusTone.neutral
                              : AppStatusTone.info,
                          icon: isReleased
                              ? Icons.swap_horiz_outlined
                              : Icons.event_available_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${a.devoteeName} • ${AppDateTimeUtils.formatDateFriendly(a.assignmentDate)}',
                      style: context.textTheme.bodySmall,
                    ),
                    if (!isReleased) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: widget.state.isMutating
                              ? null
                              : () => ref
                                  .read(imControllerProvider.notifier)
                                  .releaseAssignment(a.id),
                          child: const Text('Release Assignment'),
                        ),
                      ),
                    ],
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

class _ImAppointmentSection extends ConsumerWidget {
  const _ImAppointmentSection({required this.state});

  final ImState state;

  Future<void> _confirmResign(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Resign as Active IM?',
      message:
          'Your active IM appointment will end immediately. Only one IM can be active per centre, and the outgoing appointment must end before a new IM takes over. The new IM keeps already-booked Sevas and cannot book new ones.',
      confirmLabel: 'Resign',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final res =
        await ref.read(imControllerProvider.notifier).resignAppointment();
    if (!context.mounted) return;
    switch (res) {
      case ImSuccess():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('IM appointment ended by resignation.'),
          ),
        );
      case ImError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = state.currentAppointment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppBentoCard(
          accent: context.accentColors.orange,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('IM Appointment', style: context.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'An IM is always a devotee account (role DEVOTEE with isIm=true), never a preacher, and is exempt from Seva. '
                'One active IM per centre; outgoing IM must end before a new IM takes over. '
                'A new IM keeps already-booked Sevas and cannot book new ones.',
                style: context.textTheme.bodySmall,
              ),
              if (FeatureFlags.imAppointments && current != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Active IM: ${current.devoteeName}',
                  style: context.textTheme.titleMedium,
                ),
                Text(
                  'Since ${AppDateTimeUtils.formatDateTimeIst(current.startedAt)}',
                  style: context.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(
                label: 'Resign as Active IM',
                icon: Icons.exit_to_app_outlined,
                isLoading: state.isMutating,
                onPressed: () => _confirmResign(context, ref),
              ),
              if (FeatureFlags.imAppointments) ...[
                const SizedBox(height: AppSpacing.xs),
                if (current != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.colorScheme.error,
                      side: BorderSide(color: context.colorScheme.error),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.person_off_outlined),
                    label: const Text('Terminate Appointment'),
                    onPressed: state.isMutating
                        ? null
                        : () => _confirmTerminate(context, ref, current),
                  ),
                const SizedBox(height: AppSpacing.xs),
                AppPrimaryButton(
                  label: 'Appoint New IM',
                  icon: Icons.person_add_outlined,
                  isLoading: state.isMutating,
                  onPressed: () => _openAppointDialog(context, ref),
                ),
              ],
            ],
          ),
        ),
        if (FeatureFlags.imAppointments &&
            state.appointmentHistory.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Appointment History [Proposed]',
            style: context.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in state.appointmentHistory) ...[
            AppBentoCard(
              radius: AppRadius.cardSm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        item.devoteeName,
                        style: context.textTheme.titleMedium,
                      ),
                      AppStatusChip(
                        label: item.status.label,
                        tone: item.status == ImAppointmentStatus.active
                            ? AppStatusTone.success
                            : AppStatusTone.neutral,
                        icon: item.status == ImAppointmentStatus.active
                            ? Icons.verified_user_outlined
                            : Icons.history_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Started: ${AppDateTimeUtils.formatDateTimeIst(item.startedAt)}',
                    style: context.textTheme.bodySmall,
                  ),
                  if (item.endedAt != null)
                    Text(
                      'Ended: ${AppDateTimeUtils.formatDateTimeIst(item.endedAt!)}',
                      style: context.textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ],
    );
  }

  Future<void> _confirmTerminate(
    BuildContext context,
    WidgetRef ref,
    ImAppointmentData current,
  ) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Terminate IM Appointment?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('End ${current.devoteeName}’s active IM appointment.'),
            const SizedBox(height: AppSpacing.xs),
            AppTextField(
              controller: reasonController,
              label: 'Reason (Optional)',
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Terminate'),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true || !context.mounted) return;
    final res = await ref
        .read(imControllerProvider.notifier)
        .terminateAppointment(current.id, reason: reason);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          switch (res) {
            ImSuccess() => 'IM appointment terminated.',
            ImError(:final failure) => failure.message,
          },
        ),
      ),
    );
  }

  Future<void> _openAppointDialog(BuildContext context, WidgetRef ref) async {
    final devoteeController = TextEditingController();
    final notesController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Appoint New IM'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: devoteeController,
              label: 'Devotee ID',
              hintText: 'Active resident devotee ID',
            ),
            const SizedBox(height: AppSpacing.xs),
            AppTextField(
              controller: notesController,
              label: 'Notes (Optional)',
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Appoint'),
          ),
        ],
      ),
    );
    final devoteeId = devoteeController.text.trim();
    final notes = notesController.text.trim();
    devoteeController.dispose();
    notesController.dispose();
    if (confirmed != true || devoteeId.isEmpty || !context.mounted) return;
    final centreId = state.dashboard?.centreId ?? 'c-ggd';
    final res = await ref.read(imControllerProvider.notifier).appointIm(
          ImAppointmentCreateRequestDto(
            centreId: centreId,
            devoteeId: devoteeId,
            notes: notes.isEmpty ? null : notes,
          ),
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          switch (res) {
            ImSuccess() => 'New IM appointed.',
            ImError(:final failure) => failure.message,
          },
        ),
      ),
    );
  }
}

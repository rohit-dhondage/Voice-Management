import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/widgets/widgets.dart';
import '../../preacher/domain/preacher_models.dart';
import '../../users/data/user_repository.dart';
import '../../users/domain/user_models.dart';

/// Compact devotee self-service section mounted in Profile -> Requests:
/// - `PUT /users/me/break` (On Break toggle for Seva)
/// - `POST /residence-status-requests`
/// - `GET /residence-status-requests/me`
/// - `DELETE /residence-status-requests/{id}` (withdraw pending request)
class DevoteeRequestsCard extends ConsumerStatefulWidget {
  const DevoteeRequestsCard({super.key});

  @override
  ConsumerState<DevoteeRequestsCard> createState() =>
      _DevoteeRequestsCardState();
}

class _DevoteeRequestsCardState extends ConsumerState<DevoteeRequestsCard> {
  List<ResidenceStatusChangeItem> _requests =
      const <ResidenceStatusChangeItem>[];
  bool _onBreak = false;
  bool _loading = true;
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _onBreak = user?.onBreak ?? false;
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    final repo = ref.read(userRepositoryProvider);
    if (FeatureFlags.residenceStatusRequests) {
      final res = await repo.fetchMyResidenceStatusRequests();
      if (!mounted) return;
      if (res is UserSuccess<List<ResidenceStatusChangeItem>>) {
        setState(() => _requests = res.value);
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _toggleBreak(bool nextValue) async {
    if (_mutating) return;
    setState(() => _mutating = true);
    final res = await ref
        .read(userRepositoryProvider)
        .toggleOnBreak(onBreak: nextValue);
    if (!mounted) return;
    setState(() => _mutating = false);
    switch (res) {
      case UserSuccess(:final value):
        setState(() => _onBreak = value.onBreak);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              value.onBreak
                  ? 'On Break enabled for Seva. Sadhana tracking continues normally.'
                  : 'On Break turned off. You are active for Seva again.',
            ),
          ),
        );
      case UserError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  Future<void> _openCreateResidenceSheet() async {
    final user = ref.read(currentUserProvider);
    ResidenceStatus selected =
        user?.residenceStatus == ResidenceStatus.activeResident
            ? ResidenceStatus.nonResident
            : ResidenceStatus.activeResident;
    final reasonController = TextEditingController();

    final created = await showModalBottomSheet<(ResidenceStatus, String?)>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetCtx) => StatefulBuilder(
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
                    'Request Residence Status Change',
                    style: ctx.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Only your current assigned counsellor can approve or '
                    'reject this request.',
                    style: ctx.textTheme.bodySmall?.copyWith(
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
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Reason (Optional)',
                    controller: reasonController,
                    maxLength: 500,
                    maxLines: 3,
                    minLines: 2,
                    hintText: 'Why are you requesting this change?',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppPrimaryButton(
                    label: 'Submit Request',
                    onPressed: () => Navigator.of(ctx).pop(
                      (selected, reasonController.text.trim()),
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
    if (created == null || !mounted) return;

    setState(() => _mutating = true);
    final res = await ref
        .read(userRepositoryProvider)
        .createResidenceStatusRequest(
          requestedStatus: created.$1,
          reason: created.$2,
        );
    if (!mounted) return;
    setState(() => _mutating = false);
    switch (res) {
      case UserSuccess():
        await _load();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Residence status request sent to your current counsellor.',
            ),
          ),
        );
      case UserError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  Future<void> _withdraw(ResidenceStatusChangeItem req) async {
    final confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Withdraw Request?',
      message:
          'Withdraw your pending request to switch to ${req.requestedStatus.label}?',
      confirmLabel: 'Withdraw',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _mutating = true);
    final res = await ref
        .read(userRepositoryProvider)
        .withdrawResidenceStatusRequest(req.id);
    if (!mounted) return;
    setState(() => _mutating = false);
    switch (res) {
      case UserSuccess():
        await _load();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Residence status request withdrawn.')),
        );
      case UserError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final isIm = user?.isIm ?? false;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (FeatureFlags.userOnBreak && !isIm) ...[
          AppBentoCard(
            radius: AppRadius.cardSm,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'On Break (Seva)',
                style: textTheme.titleSmall,
              ),
              subtitle: Text(
                'Self-service pause for Seva (blocked if upcoming Sevas are '
                'uncovered). Sadhana & leaderboards continue normally.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              value: _onBreak,
              onChanged: _mutating ? null : _toggleBreak,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (FeatureFlags.residenceStatusRequests) ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Residence Status Requests', style: textTheme.titleMedium),
              AppSecondaryButton(
                label: 'New Request',
                icon: Icons.home_work_outlined,
                expand: false,
                onPressed: _mutating ? null : _openCreateResidenceSheet,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (_loading)
            const AppSkeletonList(
              itemCount: 1,
              itemHeight: 72,
              semanticLabel: 'Loading residence status requests',
            )
          else if (_requests.isEmpty)
            const AppEmptyState(
              icon: Icons.home_work_outlined,
              title: 'No residence status requests',
              message:
                  'Submit a request to change between Active Resident, '
                  'Non-resident, or Temporarily Inactive.',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final req = _requests[index];
                final isPending = req.status == 'PENDING';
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
                            '${req.previousStatus.label} → ${req.requestedStatus.label}',
                            style: textTheme.titleSmall,
                          ),
                          AppStatusChip(
                            label: req.status,
                            tone: isPending
                                ? AppStatusTone.warning
                                : (req.status == 'APPROVED'
                                    ? AppStatusTone.success
                                    : AppStatusTone.error),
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
                      if (req.reason != null && req.reason!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text('Reason: ${req.reason}', style: textTheme.bodyMedium),
                      ],
                      if (isPending) ...[
                        const SizedBox(height: AppSpacing.xs),
                        TextButton.icon(
                          onPressed: _mutating ? null : () => _withdraw(req),
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: colorScheme.error,
                          ),
                          label: Text(
                            'Withdraw Request',
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }
}

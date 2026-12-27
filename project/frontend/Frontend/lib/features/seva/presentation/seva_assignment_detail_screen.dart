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
import '../../profile/domain/profile_models.dart';
import '../data/seva_dtos.dart';
import '../data/seva_repository.dart';
import '../domain/seva_models.dart';
import 'seva_controller.dart';
import 'seva_ui_helpers.dart';

/// Full detail page for a single v0.4.0 [SevaAssignmentData].
///
/// Reads `offeringWindow` from the server-provided catalogue item (never
/// matched by hardcoded `sevaName`) and reflects the inclusive IST offering
/// notification rule from `openapi.yaml` v0.4.0.
class SevaAssignmentDetailScreen extends ConsumerWidget {
  const SevaAssignmentDetailScreen({
    super.key,
    required this.assignmentId,
  });

  final String assignmentId;

  Future<void> _openReplacementSheet(
    BuildContext context,
    WidgetRef ref,
    SevaAssignmentData assignment,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReplacementPickerSheet(assignment: assignment),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sevaControllerProvider);
    final user = ref.watch(currentUserProvider);
    final isIm = user?.isIm ?? false;
    final onBreak = user?.onBreak ?? false;
    final isTemporarilyInactive =
        user?.residenceStatus == ResidenceStatus.temporarilyInactive;
    final isNonResident =
        user?.residenceStatus == ResidenceStatus.nonResident;
    final isBlocked = isIm || onBreak || isTemporarilyInactive || isNonResident;

    final assignment = state.assignmentById(assignmentId);
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    if (assignment == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Seva Details')),
        body: SafeArea(
          child: state.isLoading
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.md),
                  child: AppSkeletonList(
                    itemCount: 2,
                    itemHeight: 120,
                    semanticLabel: 'Loading Seva assignment',
                  ),
                )
              : const AppEmptyState(
                  icon: Icons.event_busy_outlined,
                  title: 'Assignment not found',
                  message:
                      'This Seva assignment is not available in the loaded list.',
                ),
        ),
      );
    }

    final isOwn = user == null || assignment.devoteeId == user.id;
    final canAct = isOwn && !isBlocked;
    final canReport = canAct && assignment.status.canReportCompletion;
    final canReplace = FeatureFlags.sevaPeerReplacement &&
        canAct &&
        assignment.status.canRequestReplacement;
    final catalogueItem = state.catalogueItemById(assignment.sevaId);
    final offeringWindow = catalogueItem?.offeringWindow;
    final (tone, icon) = sevaAssignmentDataChipStyle(assignment.status);

    final relatedCompletions = state.completions
        .where((c) => c.assignmentId == assignment.id)
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Seva Details')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: ResponsiveConstrainedBox(
            maxWidth: AppBreakpoints.readableFormMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppBentoCard(
                  accent: canReport ? context.accentColors.orange : null,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            assignment.sevaName,
                            style: textTheme.headlineSmall,
                          ),
                          AppStatusChip(
                            label: assignment.status.label,
                            tone: tone,
                            icon: icon,
                          ),
                        ],
                      ),
                      if (catalogueItem?.description != null &&
                          catalogueItem!.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          catalogueItem.description!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      SevaMetadataRow(
                        icon: Icons.event_outlined,
                        text: formatSevaDayTitle(assignment.assignmentDate),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      SevaMetadataRow(
                        icon: Icons.person_outline,
                        text: assignment.devoteeName,
                      ),
                      if (offeringWindow != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.semanticColors.infoContainer,
                            borderRadius:
                                BorderRadius.circular(AppRadius.cardSm),
                            border: Border.all(
                              color: context.semanticColors.onInfoContainer
                                  .withValues(alpha: 0.25),
                              width: AppBorder.hairline,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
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
                                    'Offering notification window: ${offeringWindow.displayRangeIst}. '
                                    'Reporting inside this window notifies active residents immediately (at most once per assignment, even after rejection). '
                                    'Reports outside the window are saved normally without broadcasting.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: context
                                          .semanticColors.onInfoContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (canReport || canReplace) ...[
                        const SizedBox(height: AppSpacing.lg),
                        if (canReport)
                          AppPrimaryButton(
                            label: assignment.status.isRejected
                                ? 'Resubmit Completion'
                                : 'Report Completion',
                            icon: Icons.check_circle_outline,
                            onPressed: () => showSevaCompletionSheet(
                              context: context,
                              assignment: assignment,
                              isResubmission: assignment.status.isRejected,
                            ),
                          ),
                        if (canReplace) ...[
                          const SizedBox(height: AppSpacing.xs),
                          AppSecondaryButton(
                            label: 'Request Replacement',
                            icon: Icons.swap_horiz_outlined,
                            onPressed: () => _openReplacementSheet(
                              context,
                              ref,
                              assignment,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Completion History', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                if (relatedCompletions.isEmpty)
                  const AppBentoCard(
                    child: Text(
                      'No completion reports submitted for this Seva yet.',
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: relatedCompletions.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final completion = relatedCompletions[index];
                      final (vTone, vIcon) = sevaVerificationChipStyle(
                        completion.verificationStatus,
                      );
                      return AppBentoCard(
                        radius: AppRadius.cardSm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xxs,
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                Text(
                                  AppDateTimeUtils.formatDateTimeIst(
                                    completion.reportedAt,
                                  ),
                                  style: textTheme.bodySmall,
                                ),
                                AppStatusChip(
                                  label: completion.verificationStatus.label,
                                  tone: vTone,
                                  icon: vIcon,
                                ),
                              ],
                            ),
                            if (completion.remarks != null &&
                                completion.remarks!.trim().isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                completion.remarks!,
                                style: textTheme.bodyMedium,
                              ),
                            ],
                            if (completion.isRejected &&
                                completion.rejectionReason != null &&
                                completion.rejectionReason!.trim().isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Reason: ${completion.rejectionReason!}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.error,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: AppSpacing.md),
                Text('Assignment History', style: textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                FutureBuilder<SevaResult<List<AuditHistoryItem>>>(
                  future: ref
                      .read(sevaRepositoryProvider)
                      .fetchAssignmentHistory(assignment.id),
                  builder: (ctx, snap) {
                    if (!snap.hasData) {
                      return const AppSkeletonList(
                        itemCount: 1,
                        itemHeight: 60,
                        semanticLabel: 'Loading assignment history',
                      );
                    }
                    final res = snap.data!;
                    if (res is SevaError<List<AuditHistoryItem>>) {
                      return AppBentoCard(
                        child: Text(res.failure.message),
                      );
                    }
                    final events =
                        (res as SevaSuccess<List<AuditHistoryItem>>).value;
                    if (events.isEmpty) {
                      return const AppBentoCard(
                        child: Text('No workflow history recorded yet.'),
                      );
                    }
                    return Column(
                      children: [
                        for (final h in events) ...[
                          AppBentoCard(
                            radius: AppRadius.cardSm,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  h.action,
                                  style: textTheme.titleSmall,
                                ),
                                Text(
                                  '${h.actorName ?? 'System'} • ${AppDateTimeUtils.formatDateTimeIst(h.timestamp)}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (h.reason != null && h.reason!.isNotEmpty)
                                  Text(
                                    h.reason!,
                                    style: textTheme.bodySmall,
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReplacementPickerSheet extends ConsumerStatefulWidget {
  const _ReplacementPickerSheet({required this.assignment});

  final SevaAssignmentData assignment;

  @override
  ConsumerState<_ReplacementPickerSheet> createState() =>
      _ReplacementPickerSheetState();
}

class _ReplacementPickerSheetState
    extends ConsumerState<_ReplacementPickerSheet> {
  final Set<String> _selectedIds = <String>{};
  List<SevaReplacementCandidate>? _candidates;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ref
        .read(sevaRepositoryProvider)
        .fetchReplacementCandidates(widget.assignment.id);
    if (!mounted) return;
    switch (res) {
      case SevaSuccess(:final value):
        setState(() => _candidates = value);
      case SevaError(:final failure):
        setState(() => _error = failure.message);
    }
  }

  Future<void> _send() async {
    if (_selectedIds.isEmpty || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await ref
        .read(sevaControllerProvider.notifier)
        .sendReplacementRequests(
          widget.assignment.id,
          SevaReplacementRequestCreateDto(
            recipientIds: _selectedIds.toList(growable: false),
          ),
        );
    if (!mounted) return;
    switch (res) {
      case SevaSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Replacement request sent.')),
        );
      case SevaError(:final failure):
        setState(() {
          _submitting = false;
          _error = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _candidates;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Request Peer Replacement',
                style: context.textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              if (list == null && _error == null)
                const AppLoadingSkeleton(
                  height: 80,
                  borderRadius: AppRadius.cardSm,
                  semanticLabel: 'Loading eligible devotees',
                )
              else if (list != null && list.isEmpty)
                const Text('No eligible devotees found.')
              else if (list != null)
                for (final c in list)
                  CheckboxListTile(
                    value: _selectedIds.contains(c.id),
                    title: Text(c.fullName),
                    subtitle: Text('${c.uniqueId} • ${c.groupName}'),
                    onChanged: (checked) {
                      setState(() {
                        if (checked == true) {
                          _selectedIds.add(c.id);
                        } else {
                          _selectedIds.remove(c.id);
                        }
                      });
                    },
                  ),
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
                label: 'Send Request',
                icon: Icons.send_outlined,
                isLoading: _submitting,
                onPressed: _selectedIds.isEmpty ? null : _send,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/models/decision_request.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/counsellor_repository.dart';
import '../domain/counsellor_models.dart';

/// Current-assigned-counsellor queue using the dedicated endpoints:
/// - `GET /counsellor-change-requests/pending`
/// - `POST /counsellor-change-requests/{id}/decision`
///
/// Enforces SRS / Business Logic Rule: **ONLY the current assigned counsellor**
/// can approve or reject a counsellor-change request (never another preacher,
/// never self-approval). Rejections require a mandatory reason via
/// [showAppDecisionSheet].
class CounsellorChangePendingSection extends ConsumerStatefulWidget {
  const CounsellorChangePendingSection({super.key});

  @override
  ConsumerState<CounsellorChangePendingSection> createState() =>
      _CounsellorChangePendingSectionState();
}

class _CounsellorChangePendingSectionState
    extends ConsumerState<CounsellorChangePendingSection> {
  List<ApiCounsellorChangeRequest> _items = const <ApiCounsellorChangeRequest>[];
  bool _loading = true;
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    if (!FeatureFlags.counsellorChangePendingAndWithdraw) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final res =
        await ref.read(counsellorRepositoryProvider).fetchPendingForReview();
    if (!mounted) return;
    setState(() {
      if (res is CounsellorSuccess<List<ApiCounsellorChangeRequest>>) {
        _items = res.value;
      }
      _loading = false;
    });
  }

  Future<void> _decide(
    ApiCounsellorChangeRequest req,
    DecisionAction action,
  ) async {
    final dto = await showAppDecisionSheet(
      context: context,
      action: action,
      title: '${action.label} Counsellor Change',
      subtitle:
          'Requested counsellor: ${req.requestedCounsellorName ?? req.requestedCounsellorId}. '
          '${action == DecisionAction.reject ? 'A reason is mandatory.' : 'Only you (the current assigned counsellor) may approve.'}',
    );
    if (dto == null || !mounted) return;
    setState(() => _mutating = true);
    final res = await ref
        .read(counsellorRepositoryProvider)
        .decideChangeRequest(req.id, dto);
    if (!mounted) return;
    setState(() => _mutating = false);
    switch (res) {
      case CounsellorSuccess():
        await _load();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == DecisionAction.approve
                  ? 'Counsellor change approved.'
                  : 'Counsellor change rejected with reason.',
            ),
          ),
        );
      case CounsellorError(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!FeatureFlags.counsellorChangePendingAndWithdraw) {
      return const SizedBox.shrink();
    }
    final currentUser = ref.watch(currentUserProvider);
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Counsellor-Change Requests (Assigned to You)',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Only the current assigned counsellor can approve or reject. '
          'Rejections require a reason. No other preacher can decide.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_loading)
          const AppSkeletonList(
            itemCount: 1,
            itemHeight: 72,
            semanticLabel: 'Loading counsellor-change requests',
          )
        else if (_items.isEmpty)
          const AppEmptyState(
            icon: Icons.supervisor_account_outlined,
            title: 'No counsellor-change requests',
            message:
                'Requests from your assigned counselees appear here for your decision.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final req = _items[index];
              final canDecide = currentUser != null &&
                  req.currentCounsellorId == currentUser.id &&
                  req.devoteeId != currentUser.id;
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
                          'To: ${req.requestedCounsellorName ?? req.requestedCounsellorId}',
                          style: textTheme.titleSmall,
                        ),
                        const AppStatusChip(
                          label: 'Pending',
                          tone: AppStatusTone.warning,
                          icon: Icons.hourglass_top_outlined,
                        ),
                      ],
                    ),
                    if (req.reason != null && req.reason!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        req.reason!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Submitted: ${AppDateTimeUtils.formatDateTimeIst(req.createdAt)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (canDecide)
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          AppPrimaryButton(
                            label: 'Approve',
                            icon: Icons.check,
                            expand: false,
                            onPressed: _mutating
                                ? null
                                : () => _decide(req, DecisionAction.approve),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colorScheme.error,
                              side: BorderSide(color: colorScheme.error),
                            ),
                            icon: const Icon(Icons.close, size: 20),
                            label: const Text('Reject'),
                            onPressed: _mutating
                                ? null
                                : () => _decide(req, DecisionAction.reject),
                          ),
                        ],
                      )
                    else
                      const AppStatusChip(
                        label: 'Only current assigned counsellor can decide',
                        tone: AppStatusTone.neutral,
                        icon: Icons.lock_outline,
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

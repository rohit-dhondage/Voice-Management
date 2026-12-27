import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/models/decision_request.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/centre_transfer_repository.dart';
import '../domain/centre_transfer_models.dart';

/// Preacher-facing pending Centre Transfer approval queue
/// (`GET /centre-transfer-requests/pending` +
/// `POST /centre-transfer-requests/{id}/decision`, mandatory reject reason).
class CentreTransferPendingSection extends ConsumerStatefulWidget {
  const CentreTransferPendingSection({super.key});

  @override
  ConsumerState<CentreTransferPendingSection> createState() =>
      _CentreTransferPendingSectionState();
}

class _CentreTransferPendingSectionState
    extends ConsumerState<CentreTransferPendingSection> {
  List<CentreTransferRequest> _items = const <CentreTransferRequest>[];
  bool _loading = true;
  bool _mutating = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    if (!FeatureFlags.centreTransfer) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final res = await ref
        .read(centreTransferRepositoryProvider)
        .fetchPendingTransferRequests();
    if (!mounted) return;
    setState(() {
      if (res is CentreTransferSuccess<List<CentreTransferRequest>>) {
        _items = res.value;
      }
      _loading = false;
    });
  }

  Future<void> _decide(
    CentreTransferRequest req,
    DecisionAction action,
  ) async {
    final dto = await showAppDecisionSheet(
      context: context,
      action: action,
      title: '${action.label} Centre Transfer',
      subtitle:
          '${req.sourceCentreId} → ${req.destinationCentreId}. '
          '${action == DecisionAction.reject ? 'A reason is mandatory.' : 'Both counsellor and destination preacher approvals are required.'}',
    );
    if (dto == null || !mounted) return;
    setState(() => _mutating = true);
    final res = await ref
        .read(centreTransferRepositoryProvider)
        .decideTransferRequest(req.id, dto);
    if (!mounted) return;
    setState(() => _mutating = false);
    if (res is CentreTransferSuccess<CentreTransferRequest>) {
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == DecisionAction.approve
                ? 'Transfer approval recorded.'
                : 'Transfer rejected with reason.',
          ),
        ),
      );
    } else if (res is CentreTransferError<CentreTransferRequest>) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.failure.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!FeatureFlags.centreTransfer) return const SizedBox.shrink();
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Pending Centre Transfers',
          style: textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Mandatory 2-stage approval: current counsellor and destination '
          'centre preacher. Rejections require a reason.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_loading)
          const AppSkeletonList(
            itemCount: 1,
            itemHeight: 72,
            semanticLabel: 'Loading pending centre transfers',
          )
        else if (_items.isEmpty)
          const AppEmptyState(
            icon: Icons.transfer_within_a_station_outlined,
            title: 'No pending centre transfers',
            message: 'Centre transfer requests awaiting your decision appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final req = _items[index];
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
                          '${req.sourceCentreId} → ${req.destinationCentreId}',
                          style: textTheme.titleSmall,
                        ),
                        AppStatusChip(
                          label: req.status.label,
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

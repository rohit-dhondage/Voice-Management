import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_dtos.dart';
import '../../auth/data/auth_repository.dart';
import '../../profile/domain/profile_models.dart';
import '../data/registration_repository.dart';
import '../domain/registration_models.dart';

/// Displays live registration/account approval status with pull-to-refresh,
/// IST timestamps, rejection reasons, and Edit & Resubmit navigation.
class AccountStatusScreen extends ConsumerStatefulWidget {
  const AccountStatusScreen({super.key});

  @override
  ConsumerState<AccountStatusScreen> createState() =>
      _AccountStatusScreenState();
}

class _AccountStatusScreenState extends ConsumerState<AccountStatusScreen> {
  RegistrationStatusRecord? _record;
  bool _isLoading = true;
  String? _errorMessage;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isOffline = false;
    });

    final result =
        await ref.read(registrationRepositoryProvider).fetchMyStatus();
    if (!mounted) return;

    switch (result) {
      case RegistrationSuccess(:final value):
        setState(() {
          _record = value;
          _isLoading = false;
        });
      case RegistrationError(:final failure):
        setState(() {
          _isLoading = false;
          _errorMessage = failure.message;
          _isOffline = failure.isOffline;
        });
    }
  }

  Future<void> _signOut() async {
    final session = ref.read(sessionControllerProvider);
    if (session is AuthenticatedSession && session.refreshToken != null) {
      await ref.read(authRepositoryProvider).logout(
            LogoutRequestDto(refreshToken: session.refreshToken!),
          );
    }
    ref.read(sessionControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSessionState>(sessionControllerProvider, (prev, next) {
      final prevStatus =
          prev is AuthenticatedSession ? prev.user.accountStatus : null;
      final nextStatus =
          next is AuthenticatedSession ? next.user.accountStatus : null;
      if (prevStatus != nextStatus && nextStatus != null) {
        _loadStatus();
      }
    });

    final user = ref.watch(currentUserProvider);
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    final effectiveStatus = _record?.status ??
        (user?.accountStatus == AccountStatus.rejected
            ? RegistrationWorkflowStatus.rejected
            : RegistrationWorkflowStatus.pending);
    final rejectionReason =
        user?.rejectionReason ?? _record?.rejectionReason;

    final accents = context.accentColors;
    final (statusAccent, statusBorder, statusIcon, statusIconColor) =
        switch (effectiveStatus) {
      RegistrationWorkflowStatus.approved => (
          accents.green,
          null,
          Icons.check_circle_outline,
          accents.green.foreground,
        ),
      RegistrationWorkflowStatus.rejected => (
          null,
          colorScheme.error.withValues(alpha: 0.4),
          Icons.error_outline,
          colorScheme.error,
        ),
      RegistrationWorkflowStatus.pending => (
          accents.orange,
          null,
          Icons.hourglass_top_outlined,
          accents.orange.foreground,
        ),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Account Status')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadStatus,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: ResponsiveConstrainedBox(
              maxWidth: AppBreakpoints.readableFormMaxWidth,
              child: _isLoading && _record == null
                  ? const AppSkeletonList(
                      itemCount: 2,
                      itemHeight: 110,
                      semanticLabel: 'Loading account status',
                    )
                  : _errorMessage != null && _record == null
                      ? AppErrorState(
                          message: _errorMessage!,
                          isOffline: _isOffline,
                          onRetry: _loadStatus,
                        )
                      : AppBentoCard(
                          accent: statusAccent,
                          borderColor: statusBorder,
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: statusIconColor.withValues(
                                        alpha: 0.14,
                                      ),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: statusIconColor.withValues(
                                          alpha: 0.35,
                                        ),
                                        width: AppBorder.hairline,
                                      ),
                                    ),
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.all(AppSpacing.xs),
                                      child: Icon(
                                        statusIcon,
                                        size: 22,
                                        color: statusIconColor,
                                      ),
                                    ),
                                  ),
                                  AppStatusChip(
                                    label: effectiveStatus.label,
                                    icon: statusIcon,
                                    tone: switch (effectiveStatus) {
                                      RegistrationWorkflowStatus.approved =>
                                        AppStatusTone.success,
                                      RegistrationWorkflowStatus.rejected =>
                                        AppStatusTone.error,
                                      RegistrationWorkflowStatus.pending =>
                                        AppStatusTone.warning,
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                switch (effectiveStatus) {
                                  RegistrationWorkflowStatus.approved =>
                                    'Registration Approved',
                                  RegistrationWorkflowStatus.rejected =>
                                    'Registration Needs Updates',
                                  RegistrationWorkflowStatus.pending =>
                                    'Awaiting Preacher Approval',
                                },
                                style: textTheme.headlineSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                switch (effectiveStatus) {
                                  RegistrationWorkflowStatus.approved =>
                                    'Your account has been approved by a preacher of your centre.',
                                  RegistrationWorkflowStatus.rejected =>
                                    rejectionReason ??
                                        'Your registration was rejected. Please review your details and resubmit.',
                                  RegistrationWorkflowStatus.pending =>
                                    'All authorised preachers of your selected centre can review your request. The first decision resolves it.',
                                },
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (_record != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.cardSm,
                                    ),
                                    border: Border.all(
                                      color: colorScheme.outlineVariant,
                                      width: AppBorder.hairline,
                                    ),
                                  ),
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.all(AppSpacing.sm),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Submitted: ${AppDateTimeUtils.formatDateTimeIst(_record!.submittedAt)}',
                                          style: textTheme.bodySmall,
                                        ),
                                        if (_record!.reviewedAt != null) ...[
                                          const SizedBox(
                                            height: AppSpacing.xxs,
                                          ),
                                          Text(
                                            'Reviewed: ${AppDateTimeUtils.formatDateTimeIst(_record!.reviewedAt!)}',
                                            style: textTheme.bodySmall,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                              if (effectiveStatus ==
                                  RegistrationWorkflowStatus.rejected) ...[
                                AppPrimaryButton(
                                  label: 'Edit & Resubmit',
                                  icon: Icons.edit_outlined,
                                  onPressed: () => context.push(
                                    '${AppRoutes.registerPath}?mode=resubmit',
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                              ],
                              AppSecondaryButton(
                                label: 'Refresh Status',
                                icon: Icons.refresh,
                                isLoading: _isLoading,
                                onPressed: _loadStatus,
                              ),
                              if (FeatureFlags.registrationHistory &&
                                  _record != null) ...[
                                const SizedBox(height: AppSpacing.xs),
                                AppSecondaryButton(
                                  label: 'View Decision History',
                                  icon: Icons.history_outlined,
                                  onPressed: () {
                                    final regId = _record!.id;
                                    final future = ref
                                        .read(registrationRepositoryProvider)
                                        .fetchRegistrationHistory(regId);
                                    showModalBottomSheet<void>(
                                      context: context,
                                      useSafeArea: true,
                                      builder: (sheetCtx) => Padding(
                                        padding:
                                            const EdgeInsets.all(AppSpacing.md),
                                        child: FutureBuilder<
                                            RegistrationResult<
                                                List<AuditHistoryItem>>>(
                                          future: future,
                                          builder: (ctx, snap) {
                                            if (!snap.hasData) {
                                              return const AppSkeletonList(
                                                itemCount: 2,
                                                itemHeight: 64,
                                                semanticLabel:
                                                    'Loading decision history',
                                              );
                                            }
                                            final res = snap.data!;
                                            if (res is RegistrationError<
                                                List<AuditHistoryItem>>) {
                                              return AppErrorState(
                                                message: res.failure.message,
                                                isOffline:
                                                    res.failure.isOffline,
                                                onRetry: () =>
                                                    Navigator.of(sheetCtx)
                                                        .pop(),
                                              );
                                            }
                                            final items = (res
                                                    as RegistrationSuccess<
                                                        List<AuditHistoryItem>>)
                                                .value;
                                            return SingleChildScrollView(
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Text(
                                                    'Registration History',
                                                    style: ctx
                                                        .textTheme.titleLarge,
                                                  ),
                                                  const SizedBox(
                                                    height: AppSpacing.sm,
                                                  ),
                                                  for (final h in items) ...[
                                                    Text(
                                                      '${h.action}${h.newValue != null ? ' → ${h.newValue}' : ''}',
                                                      style: ctx
                                                          .textTheme.titleSmall,
                                                    ),
                                                    Text(
                                                      '${h.actorName ?? 'System'} • ${AppDateTimeUtils.formatDateTimeIst(h.timestamp)}',
                                                      style: ctx
                                                          .textTheme.bodySmall,
                                                    ),
                                                    if (h.reason != null &&
                                                        h.reason!.isNotEmpty)
                                                      Text(
                                                        h.reason!,
                                                        style: ctx.textTheme
                                                            .bodySmall,
                                                      ),
                                                    const SizedBox(
                                                      height: AppSpacing.sm,
                                                    ),
                                                  ],
                                                  AppSecondaryButton(
                                                    label: 'Close',
                                                    onPressed: () =>
                                                        Navigator.of(sheetCtx)
                                                            .pop(),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                              if (kDebugMode && AppEnv.useMock) ...[
                                const SizedBox(height: AppSpacing.xs),
                                AppPrimaryButton(
                                  label: 'Simulate Approval (Mock Devotee)',
                                  icon: Icons.check_circle_outline,
                                  onPressed: ref
                                      .read(sessionControllerProvider.notifier)
                                      .useMockDevotee,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.xs),
                              TextButton(
                                onPressed: _signOut,
                                child: const Text('Back to Sign In'),
                              ),
                            ],
                          ),
                        ),
            ),
          ),
        ),
      ),
    );
  }
}

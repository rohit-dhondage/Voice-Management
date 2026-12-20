import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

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

    final isRejectedFromUser =
        user?.accountStatus == AccountStatus.rejected;
    final effectiveStatus = isRejectedFromUser
        ? RegistrationWorkflowStatus.rejected
        : (_record?.status ?? RegistrationWorkflowStatus.pending);
    final rejectionReason =
        user?.rejectionReason ?? _record?.rejectionReason;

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
                      : Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    AppStatusChip(
                                      label: effectiveStatus.label,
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
                                  Text(
                                    'Submitted: ${AppDateTimeUtils.formatDateTimeIst(_record!.submittedAt)}',
                                    style: textTheme.bodySmall,
                                  ),
                                  if (_record!.reviewedAt != null) ...[
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      'Reviewed: ${AppDateTimeUtils.formatDateTimeIst(_record!.reviewedAt!)}',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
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
                                const SizedBox(height: AppSpacing.xs),
                                AppPrimaryButton(
                                  label: 'Simulate Approval (Mock Devotee)',
                                  icon: Icons.check_circle_outline,
                                  onPressed: ref
                                      .read(sessionControllerProvider.notifier)
                                      .useMockDevotee,
                                ),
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
      ),
    );
  }
}

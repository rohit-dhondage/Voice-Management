import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_dtos.dart';
import '../../auth/data/auth_repository.dart';
import '../../centres/presentation/centre_detail_sheet.dart';
import '../../counsellor/data/counsellor_repository.dart';
import '../../counsellor/domain/counsellor_models.dart';
import '../data/profile_dtos.dart';
import '../data/profile_repository.dart';
import '../domain/profile_models.dart';
import 'devotee_requests_card.dart';
import 'profile_controller.dart';
import 'profile_photo_picker_sheet.dart';

/// User Profile, Mobile Change OTP, Counsellor Change & Proposed Centre Transfer.
///
/// Strictly adheres to `openapi.yaml` (v0.2.0):
/// - Residence status change requests are NOT in v0.2.0, so residence status is
///   displayed read-only with a note rather than inventing endpoints.
/// - Centre transfer & centre history endpoints carry `x-proposed: true` and
///   are labelled `[Proposed]` in the UI.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileControllerProvider);
    final controller = ref.read(profileControllerProvider.notifier);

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
              _ProfileSectionSelector(
                selected: state.section,
                onSelected: controller.selectSection,
              ),
              const SizedBox(height: AppSpacing.md),
              if (state.isLoading && state.profile == null)
                const AppSkeletonList(
                  itemCount: 4,
                  itemHeight: 112,
                  semanticLabel: 'Loading profile',
                )
              else if (state.errorMessage != null && state.profile == null)
                AppErrorState(
                  message: state.errorMessage!,
                  isOffline: state.isOffline,
                  onRetry: controller.refresh,
                )
              else if (state.profile != null)
                switch (state.section) {
                  ProfileSection.overview => _OverviewSection(state: state),
                  ProfileSection.requests => _RequestsSection(state: state),
                  ProfileSection.history => _HistorySection(state: state),
                },
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSectionSelector extends StatelessWidget {
  const _ProfileSectionSelector({
    required this.selected,
    required this.onSelected,
  });

  final ProfileSection selected;
  final ValueChanged<ProfileSection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final section in ProfileSection.values)
          ChoiceChip(
            label: Text(section.label),
            selected: selected == section,
            onSelected: (_) => onSelected(section),
            avatar: Icon(
              switch (section) {
                ProfileSection.overview => Icons.person_outline,
                ProfileSection.requests => Icons.swap_horiz_outlined,
                ProfileSection.history => Icons.history_outlined,
              },
              size: 18,
            ),
          ),
      ],
    );
  }
}

// =============================================================================
// 1. OVERVIEW
// =============================================================================

class _OverviewSection extends ConsumerWidget {
  const _OverviewSection({required this.state});

  final ProfileState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = state.profile!;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final themeController = ref.read(themeModeProvider.notifier);
    final sessionController = ref.read(sessionControllerProvider.notifier);

    final groupAccent = profile.group != null
        ? context.accentColors.forGroup(profile.group!.name)
        : context.accentColors.blue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppBentoCard(
          accent: groupAccent,
          radius: AppRadius.cardLg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: groupAccent.tint,
                      border: Border.all(
                        color: groupAccent.foreground.withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: () {
                        final resolvedPhotoUrl =
                            AppEnv.resolveMediaUrl(profile.profilePhotoUrl);
                        final initialsFallback = Center(
                          child: Semantics(
                            label: 'Avatar initials for ${profile.fullName}',
                            child: Text(
                              profile.initials,
                              style: textTheme.titleLarge?.copyWith(
                                color: groupAccent.foreground,
                              ),
                            ),
                          ),
                        );
                        if (resolvedPhotoUrl == null ||
                            resolvedPhotoUrl.isEmpty) {
                          return initialsFallback;
                        }
                        return ClipOval(
                          child: Image.network(
                            resolvedPhotoUrl,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            semanticLabel: 'Profile photo for ${profile.fullName}',
                            errorBuilder: (_, _, _) => initialsFallback,
                          ),
                        );
                      }(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.fullName, style: textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Member ID: ${profile.uniqueId}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppStatusChip(
                    label: profile.role.label,
                    tone: AppStatusTone.info,
                    icon: Icons.badge_outlined,
                  ),
                  if (profile.isCentreHead)
                    const AppStatusChip(
                      label: 'Head Preacher',
                      tone: AppStatusTone.info,
                      icon: Icons.verified_user_outlined,
                    ),
                  AppStatusChip(
                    label: profile.accountStatus.label,
                    tone: profile.accountStatus == AccountStatus.active
                        ? AppStatusTone.success
                        : AppStatusTone.warning,
                  ),
                  AppStatusChip(
                    label: profile.residenceStatus.label,
                    tone: profile.residenceStatus ==
                            ResidenceStatus.temporarilyInactive
                        ? AppStatusTone.warning
                        : AppStatusTone.neutral,
                    icon: Icons.home_outlined,
                  ),
                ],
              ),
              const Divider(height: AppSpacing.lg),
              _ProfileInfoRow(
                icon: Icons.phone_outlined,
                label: 'Mobile',
                value: profile.mobileNumber,
              ),
              const SizedBox(height: AppSpacing.xs),
              _ProfileInfoRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: profile.email ?? 'Not provided',
              ),
              const SizedBox(height: AppSpacing.xs),
              _ProfileInfoRow(
                icon: Icons.location_city_outlined,
                label: 'Centre',
                value: profile.centre?.name ?? '—',
                onTap: profile.centre == null
                    ? null
                    : () => showCentreDetailSheet(
                          context: context,
                          ref: ref,
                          centreId: profile.centre!.id,
                        ),
              ),
              const SizedBox(height: AppSpacing.xs),
              _ProfileInfoRow(
                icon: Icons.groups_outlined,
                label: 'Sadhana Group',
                value: profile.group?.name ?? '—',
              ),
              const SizedBox(height: AppSpacing.xs),
              _ProfileInfoRow(
                icon: Icons.supervisor_account_outlined,
                label: 'Counsellor',
                value: profile.counsellor?.name ?? '—',
              ),
              const SizedBox(height: AppSpacing.xs),
              _ProfileInfoRow(
                icon: Icons.event_outlined,
                label: 'Joined',
                value: AppDateTimeUtils.formatDateFriendly(
                  AppDateTimeUtils.toIstWallClock(profile.createdAt),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  AppPrimaryButton(
                    label: 'Edit Profile',
                    icon: Icons.edit_outlined,
                    expand: false,
                    onPressed: state.isMutating
                        ? null
                        : () => _showEditProfileSheet(
                              context: context,
                              profile: profile,
                            ),
                  ),
                  AppSecondaryButton(
                    label: 'Change Photo',
                    icon: Icons.photo_camera_outlined,
                    expand: false,
                    onPressed: state.isMutating
                        ? null
                        : () => showProfilePhotoPickerSheet(
                              context: context,
                              ref: ref,
                            ),
                  ),
                  AppSecondaryButton(
                    label: 'Change Mobile',
                    icon: Icons.phonelink_setup_outlined,
                    expand: false,
                    onPressed: state.isMutating
                        ? null
                        : () => _showMobileChangeSheet(
                              context: context,
                              currentMobile: profile.mobileNumber,
                            ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.bentoGap),
        AppBentoCard(
          radius: AppRadius.cardSm,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.lock_outline,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Residence Status (Read-Only)',
                      style: textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Current status: ${profile.residenceStatus.label}. '
                'Protected fields (role, Member ID, centre, counsellor, and '
                'residence status) cannot be edited directly. '
                'Residence status change endpoints are marked x-proposed in '
                'the API contract (v0.4.0) and remain disabled behind a feature flag.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.bentoGap),
        AppBentoCard(
          radius: AppRadius.cardSm,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: SwitchListTile.adaptive(
            title: Text(
              'Daily 9 PM IST Sadhana Reminder',
              style: textTheme.titleSmall,
            ),
            subtitle: Text(
              'Remind me to fill my daily Sadhana card',
              style: textTheme.bodySmall,
            ),
            value: profile.dailySadhanaReminderEnabled,
            onChanged: state.isMutating
                ? null
                : (val) => ref
                    .read(profileControllerProvider.notifier)
                    .updateNotificationSettings(val),
          ),
        ),
        const SizedBox(height: AppSpacing.bentoGap),
        AppBentoCard(
          radius: AppRadius.cardSm,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Appearance', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final mode in ThemeMode.values)
                    ChoiceChip(
                      label: Text(switch (mode) {
                        ThemeMode.system => 'System',
                        ThemeMode.light => 'Light',
                        ThemeMode.dark => 'Dark',
                      }),
                      selected: themeMode == mode,
                      onSelected: (_) => themeController.setMode(mode),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (kDebugMode && AppEnv.useMock) ...[
          const SizedBox(height: AppSpacing.bentoGap),
          AppBentoCard(
            radius: AppRadius.cardSm,
            padding: EdgeInsets.zero,
            child: ExpansionTile(
              title: Text(
                'Dev Tools (Emulator Testing)',
                style: textTheme.titleSmall,
              ),
              subtitle: Text(
                'Switch mock role or verify route guards',
                style: textTheme.bodySmall,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppSecondaryButton(
                      label: 'Devotee',
                      expand: false,
                      onPressed: sessionController.useMockDevotee,
                    ),
                    AppSecondaryButton(
                      label: 'Preacher',
                      expand: false,
                      onPressed: sessionController.useMockPreacher,
                    ),
                    AppSecondaryButton(
                      label: 'IM',
                      expand: false,
                      onPressed: sessionController.useMockIm,
                    ),
                    AppSecondaryButton(
                      label: 'Pending',
                      expand: false,
                      onPressed: sessionController.useMockPending,
                    ),
                    AppSecondaryButton(
                      label: 'Rejected',
                      expand: false,
                      onPressed: sessionController.useMockRejected,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppSecondaryButton(
                      label: 'Test /preacher guard',
                      expand: false,
                      onPressed: () => context.go(AppRoutes.preacherPath),
                    ),
                    AppSecondaryButton(
                      label: 'Test /im guard',
                      expand: false,
                      onPressed: () => context.go(AppRoutes.imPath),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          label: 'Sign out',
          icon: Icons.logout,
          isDestructive: true,
          onPressed: () async {
            final confirm = await showAppConfirmationDialog(
              context: context,
              title: 'Sign out?',
              message: 'You will be redirected to the login screen.',
              confirmLabel: 'Sign out',
              isDestructive: true,
            );
            if (!confirm) return;
            final session = ref.read(sessionControllerProvider);
            if (session is AuthenticatedSession &&
                session.refreshToken != null) {
              await ref.read(authRepositoryProvider).logout(
                    LogoutRequestDto(refreshToken: session.refreshToken!),
                  );
            }
            sessionController.signOut();
          },
        ),
        const SizedBox(height: AppSpacing.xs),
        AppSecondaryButton(
          label: 'Request Account Deletion',
          icon: Icons.delete_outline,
          onPressed: () async {
            final confirm = await showAppConfirmationDialog(
              context: context,
              title: 'Request Account Deletion?',
              message:
                  'Your deletion request will be sent to the Developer/Administrator. '
                  'Once processed, your personal data will be anonymised while '
                  'historical Sadhana scores are preserved.',
              confirmLabel: 'Submit Request',
              isDestructive: true,
            );
            if (!confirm || !context.mounted) return;
            final res =
                await ref.read(profileRepositoryProvider).requestAccountDeletion();
            if (!context.mounted) return;
            final message = switch (res) {
              ProfileSuccess() =>
                'Account deletion request submitted (pending admin processing).',
              ProfileError(:final failure) => failure.message,
            };
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
          },
        ),
      ],
    );
  }
}

// =============================================================================
// 2. COUNSELLOR CHANGE & CENTRE TRANSFER REQUESTS
// =============================================================================

class _RequestsSection extends ConsumerWidget {
  const _RequestsSection({required this.state});

  final ProfileState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = state.profile!;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DevoteeRequestsCard(),
        // Counsellor Change
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Counsellor Change', style: textTheme.titleMedium),
            AppPrimaryButton(
              label: 'Request Change',
              icon: Icons.supervisor_account_outlined,
              expand: false,
              onPressed: state.isMutating
                  ? null
                  : () => _showCounsellorChangeSheet(
                        context: context,
                        currentCounsellorId: profile.counsellor?.id,
                        counsellors: state.counsellors,
                      ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'You may choose any registered preacher (including another centre). '
          'Only your current counsellor can approve or reject. Your centre and '
          'Member ID remain unchanged.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.counsellorRequests.isEmpty)
          const AppEmptyState(
            icon: Icons.supervisor_account_outlined,
            title: 'No counsellor-change requests',
            message: 'Your submitted counsellor-change requests will appear here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.counsellorRequests.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final req = state.counsellorRequests[index];
              final (tone, icon) = switch (req.status) {
                CounsellorChangeStatus.pending => (
                    AppStatusTone.warning,
                    Icons.hourglass_top_outlined,
                  ),
                CounsellorChangeStatus.approved => (
                    AppStatusTone.success,
                    Icons.check_circle_outline,
                  ),
                CounsellorChangeStatus.rejected => (
                    AppStatusTone.error,
                    Icons.cancel_outlined,
                  ),
                CounsellorChangeStatus.withdrawn => (
                    AppStatusTone.neutral,
                    Icons.remove_circle_outline,
                  ),
              };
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
                          req.requestedCounsellorName ??
                              state.counsellorNameById(
                                req.requestedCounsellorId,
                              ),
                          style: textTheme.titleSmall,
                        ),
                        AppStatusChip(
                          label: req.status.label,
                          tone: tone,
                          icon: icon,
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
                      const SizedBox(height: AppSpacing.xs),
                      Text('Reason: ${req.reason}', style: textTheme.bodyMedium),
                    ],
                    if (req.decisionReason != null &&
                        req.decisionReason!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Decision note: ${req.decisionReason}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                    ],
                    if (req.status == CounsellorChangeStatus.pending) ...[
                      const SizedBox(height: AppSpacing.xs),
                      TextButton.icon(
                        onPressed: state.isMutating
                            ? null
                            : () async {
                                final confirmed =
                                    await showAppConfirmationDialog(
                                  context: context,
                                  title: 'Withdraw Request?',
                                  message:
                                      'Withdraw this pending counsellor-change request?',
                                  confirmLabel: 'Withdraw',
                                  isDestructive: true,
                                );
                                if (!confirmed || !context.mounted) return;
                                final res = await ref
                                    .read(counsellorRepositoryProvider)
                                    .withdrawChangeRequest(req.id);
                                if (!context.mounted) return;
                                if (res is CounsellorSuccess<void>) {
                                  await ref
                                      .read(profileControllerProvider.notifier)
                                      .refresh();
                                }
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      switch (res) {
                                        CounsellorSuccess() =>
                                          'Counsellor-change request withdrawn.',
                                        CounsellorError(:final failure) =>
                                          failure.message,
                                      },
                                    ),
                                  ),
                                );
                              },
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

        // Centre Transfer [Proposed]
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Centre Transfer [Proposed]', style: textTheme.titleMedium),
            AppSecondaryButton(
              label: 'Request Transfer',
              icon: Icons.transfer_within_a_station_outlined,
              expand: false,
              onPressed: state.isMutating
                  ? null
                  : () => _showCentreTransferSheet(
                        context: context,
                        currentCentreId: profile.centre?.id,
                        centres: state.centres,
                      ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          'Marked x-proposed in openapi.yaml (v0.2.0). Requires two mandatory '
          'approvals: your current counsellor and a designated preacher of the '
          'destination centre. A new Member ID is issued while keeping your old '
          'ID and all historical records.',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.transferRequests.isEmpty)
          const AppEmptyState(
            icon: Icons.location_city_outlined,
            title: 'No centre transfer requests',
            message: 'Submitted transfer requests will track both approvals here.',
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.transferRequests.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final req = state.transferRequests[index];
              final (tone, icon) = switch (req.status) {
                CentreTransferStatus.pendingCurrentCounsellor ||
                CentreTransferStatus.pendingDestinationPreacher =>
                  (AppStatusTone.warning, Icons.hourglass_top_outlined),
                CentreTransferStatus.approved => (
                    AppStatusTone.success,
                    Icons.check_circle_outline,
                  ),
                CentreTransferStatus.rejected => (
                    AppStatusTone.error,
                    Icons.cancel_outlined,
                  ),
              };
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
                          '${state.centreNameById(req.sourceCentreId)} → '
                          '${state.centreNameById(req.destinationCentreId)}',
                          style: textTheme.titleSmall,
                        ),
                        AppStatusChip(
                          label: req.status.label,
                          tone: tone,
                          icon: icon,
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
                      const SizedBox(height: AppSpacing.xs),
                      Text('Reason: ${req.reason}', style: textTheme.bodyMedium),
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

// =============================================================================
// 3. HISTORY
// =============================================================================

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.state});

  final ProfileState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Account Audit History', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        if (state.history.isEmpty)
          const AppEmptyState(
            icon: Icons.history_outlined,
            title: 'No account history yet',
            message: 'Profile, group, and counsellor changes will appear here.',
          )
        else
          _AuditHistoryList(items: state.history),
        const SizedBox(height: AppSpacing.lg),
        Text('Centre Membership History [Proposed]', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        if (state.centreHistory.isEmpty)
          const AppEmptyState(
            icon: Icons.location_city_outlined,
            title: 'No centre history yet',
            message: 'Historical centre memberships and transfers appear here.',
          )
        else
          _AuditHistoryList(items: state.centreHistory),
      ],
    );
  }
}

class _AuditHistoryList extends StatelessWidget {
  const _AuditHistoryList({required this.items});

  final List<AuditHistoryItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, index) {
        final item = items[index];
        return AppBentoCard(
          radius: AppRadius.cardSm,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.action.replaceAll('_', ' '),
                style: textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                AppDateTimeUtils.formatDateTimeIst(item.timestamp),
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (item.previousValue != null || item.newValue != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.previousValue != null
                      ? '${item.previousValue} → ${item.newValue ?? '—'}'
                      : (item.newValue ?? '—'),
                  style: textTheme.bodyMedium,
                ),
              ],
              if (item.actorName != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'By: ${item.actorName}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (item.reason != null && item.reason!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Reason: ${item.reason}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// =============================================================================
// BOTTOM SHEETS
// =============================================================================

Future<void> _showEditProfileSheet({
  required BuildContext context,
  required UserProfile profile,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _EditProfileSheet(profile: profile),
  );
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _photoUrlController;
  bool _isSubmitting = false;
  String? _submitError;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.fullName);
    _emailController = TextEditingController(text: widget.profile.email ?? '');
    _photoUrlController = TextEditingController(
      text: widget.profile.profilePhotoUrl ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _submitError = null;
      _fieldErrors = const <String, String>{};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final result =
        await ref.read(profileControllerProvider.notifier).updateProfile(
              UpdateUserProfileRequestDto(
                fullName: _nameController.text.trim(),
                email: _emailController.text.trim(),
                profilePhotoUrl: _photoUrlController.text.trim(),
              ),
            );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case ProfileSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully.')),
        );
      case ProfileError(:final failure):
        setState(() {
          _submitError = failure.message;
          _fieldErrors = failure.fieldErrors;
        });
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
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Edit Profile', style: context.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Only name, email, and photo URL can be edited. Role, Member ID, '
                'centre, counsellor, and residence status are protected.',
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Full Name',
                isRequired: true,
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                errorText: _fieldErrors['fullName'],
                enabled: !_isSubmitting,
                validator: (value) {
                  final t = value?.trim() ?? '';
                  if (t.length < 2) {
                    return 'Full name must be at least 2 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Email Address',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                errorText: _fieldErrors['email'],
                enabled: !_isSubmitting,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Profile Photo URL (Optional)',
                controller: _photoUrlController,
                keyboardType: TextInputType.url,
                helperText:
                    'Supports JPEG/PNG/WebP up to 5 MB via backend upload (picker TBD).',
                enabled: !_isSubmitting,
              ),
              if (_submitError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _submitError!,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                label: 'Save Profile',
                icon: Icons.check,
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showMobileChangeSheet({
  required BuildContext context,
  required String currentMobile,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _MobileChangeSheet(currentMobile: currentMobile),
  );
}

class _MobileChangeSheet extends ConsumerStatefulWidget {
  const _MobileChangeSheet({required this.currentMobile});

  final String currentMobile;

  @override
  ConsumerState<_MobileChangeSheet> createState() => _MobileChangeSheetState();
}

class _MobileChangeSheetState extends ConsumerState<_MobileChangeSheet> {
  final _mobileController = TextEditingController();
  final _otpController = TextEditingController();
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  bool _otpSent = false;
  bool _isSubmitting = false;
  String? _error;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _mobileController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  String get _fullMobile => '+91${_mobileController.text.trim()}';

  Future<void> _requestOtp() async {
    if (_isSubmitting) return;
    setState(() {
      _error = null;
      _fieldErrors = const <String, String>{};
    });
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(_mobileController.text.trim())) {
      setState(() {
        _fieldErrors = const <String, String>{
          'newMobileNumber': 'Enter a valid 10-digit Indian mobile number.',
        };
      });
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await ref
        .read(profileControllerProvider.notifier)
        .requestMobileChange(
          MobileChangeRequestDto(newMobileNumber: _fullMobile),
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case ProfileSuccess(:final value):
        setState(() => _otpSent = true);
        _startCooldown(value.resendAfterSeconds);
      case ProfileError(:final failure):
        setState(() {
          _error = failure.message;
          _fieldErrors = failure.fieldErrors;
        });
    }
  }

  Future<void> _verifyOtp() async {
    if (_isSubmitting) return;
    setState(() {
      _error = null;
      _fieldErrors = const <String, String>{};
    });
    final otp = _otpController.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() {
        _fieldErrors = const <String, String>{
          'otp': 'Enter the 6-digit OTP.',
        };
      });
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await ref
        .read(profileControllerProvider.notifier)
        .verifyMobileChange(
          MobileChangeVerifyRequestDto(
            newMobileNumber: _fullMobile,
            otp: otp,
          ),
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case ProfileSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mobile number updated successfully.')),
        );
      case ProfileError(:final failure):
        setState(() {
          _error = failure.message;
          _fieldErrors = failure.fieldErrors;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = context.textTheme;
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
            Text('Change Mobile Number', style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Current: ${widget.currentMobile}. OTP expires in 5 minutes with '
              'a 45-second resend cooldown.',
              style: textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'New Mobile Number (+91)',
              isRequired: true,
              controller: _mobileController,
              keyboardType: TextInputType.phone,
              hintText: '9876543211',
              prefixIcon: const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [Text('+91')],
                ),
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              enabled: !_isSubmitting && !_otpSent,
              errorText: _fieldErrors['newMobileNumber'],
            ),
            if (_otpSent) ...[
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: '6-Digit OTP',
                isRequired: true,
                controller: _otpController,
                keyboardType: TextInputType.number,
                hintText: '123456',
                helperText: 'Demo OTP: 123456 • Unlimited retries allowed.',
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                enabled: !_isSubmitting,
                errorText: _fieldErrors['otp'],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                _error!,
                style: textTheme.bodyMedium?.copyWith(
                  color: context.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (!_otpSent)
              AppPrimaryButton(
                label: 'Send OTP',
                icon: Icons.sms_outlined,
                isLoading: _isSubmitting,
                onPressed: _requestOtp,
              )
            else ...[
              AppPrimaryButton(
                label: 'Verify & Update Mobile',
                icon: Icons.verified_outlined,
                isLoading: _isSubmitting,
                onPressed: _verifyOtp,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppSecondaryButton(
                label: _cooldownSeconds > 0
                    ? 'Resend OTP in ${_cooldownSeconds}s'
                    : 'Resend OTP',
                onPressed:
                    (_cooldownSeconds > 0 || _isSubmitting) ? null : _requestOtp,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> _showCounsellorChangeSheet({
  required BuildContext context,
  required String? currentCounsellorId,
  required List<ProfileCounsellorSummary> counsellors,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CounsellorChangeSheet(
      currentCounsellorId: currentCounsellorId,
      counsellors: counsellors,
    ),
  );
}

class _CounsellorChangeSheet extends ConsumerStatefulWidget {
  const _CounsellorChangeSheet({
    required this.currentCounsellorId,
    required this.counsellors,
  });

  final String? currentCounsellorId;
  final List<ProfileCounsellorSummary> counsellors;

  @override
  ConsumerState<_CounsellorChangeSheet> createState() =>
      _CounsellorChangeSheetState();
}

class _CounsellorChangeSheetState
    extends ConsumerState<_CounsellorChangeSheet> {
  final _reasonController = TextEditingController();
  String? _selectedId;
  bool _isSubmitting = false;
  String? _error;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void initState() {
    super.initState();
    final eligible = widget.counsellors
        .where((c) => c.id != widget.currentCounsellorId)
        .toList(growable: false);
    if (eligible.isNotEmpty) _selectedId = eligible.first.id;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || _selectedId == null) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
      _fieldErrors = const <String, String>{};
    });
    final reason = _reasonController.text.trim();
    final result = await ref
        .read(profileControllerProvider.notifier)
        .requestCounsellorChange(
          CounsellorChangeRequestCreateDto(
            requestedCounsellorId: _selectedId!,
            reason: reason.isEmpty ? null : reason,
          ),
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case ProfileSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Request sent to your current counsellor for approval.',
            ),
          ),
        );
      case ProfileError(:final failure):
        setState(() {
          _error = failure.message;
          _fieldErrors = failure.fieldErrors;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final options = widget.counsellors
        .where((c) => c.id != widget.currentCounsellorId)
        .toList(growable: false);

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
            Text('Request Counsellor Change', style: context.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Only your current counsellor can approve or reject this request.',
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'New Counsellor *',
                errorText: _fieldErrors['requestedCounsellorId'],
              ),
              items: [
                for (final c in options)
                  DropdownMenuItem<String>(
                    value: c.id,
                    child: Text(
                      c.centreName != null ? '${c.name} (${c.centreName})' : c.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (v) => setState(() => _selectedId = v),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Reason (Optional)',
              controller: _reasonController,
              maxLength: 500,
              maxLines: 3,
              minLines: 2,
              enabled: !_isSubmitting,
            ),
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
              label: 'Submit Request',
              icon: Icons.send_outlined,
              isLoading: _isSubmitting,
              onPressed: _selectedId == null ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showCentreTransferSheet({
  required BuildContext context,
  required String? currentCentreId,
  required List<ProfileCentreSummary> centres,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CentreTransferSheet(
      currentCentreId: currentCentreId,
      centres: centres,
    ),
  );
}

class _CentreTransferSheet extends ConsumerStatefulWidget {
  const _CentreTransferSheet({
    required this.currentCentreId,
    required this.centres,
  });

  final String? currentCentreId;
  final List<ProfileCentreSummary> centres;

  @override
  ConsumerState<_CentreTransferSheet> createState() =>
      _CentreTransferSheetState();
}

class _CentreTransferSheetState extends ConsumerState<_CentreTransferSheet> {
  final _reasonController = TextEditingController();
  String? _selectedId;
  bool _isSubmitting = false;
  String? _error;
  Map<String, String> _fieldErrors = const <String, String>{};

  @override
  void initState() {
    super.initState();
    final eligible = widget.centres
        .where((c) => c.id != widget.currentCentreId)
        .toList(growable: false);
    if (eligible.isNotEmpty) _selectedId = eligible.first.id;
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || _selectedId == null) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
      _fieldErrors = const <String, String>{};
    });
    final reason = _reasonController.text.trim();
    final result = await ref
        .read(profileControllerProvider.notifier)
        .requestCentreTransfer(
          CentreTransferRequestCreateDto(
            destinationCentreId: _selectedId!,
            reason: reason.isEmpty ? null : reason,
          ),
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    switch (result) {
      case ProfileSuccess():
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Centre transfer request submitted (awaiting current counsellor first).',
            ),
          ),
        );
      case ProfileError(:final failure):
        setState(() {
          _error = failure.message;
          _fieldErrors = failure.fieldErrors;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final options = widget.centres
        .where((c) => c.id != widget.currentCentreId)
        .toList(growable: false);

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
            Text('Request Centre Transfer [Proposed]',
                style: context.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Requires two mandatory approvals: your current counsellor and a '
              'designated preacher of the destination centre.',
              style: context.textTheme.bodySmall?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Destination Centre *',
                errorText: _fieldErrors['destinationCentreId'],
              ),
              items: [
                for (final c in options)
                  DropdownMenuItem<String>(
                    value: c.id,
                    child: Text(c.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (v) => setState(() => _selectedId = v),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Reason (Optional)',
              controller: _reasonController,
              maxLength: 500,
              maxLines: 3,
              minLines: 2,
              enabled: !_isSubmitting,
            ),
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
              label: 'Submit Transfer Request',
              icon: Icons.send_outlined,
              isLoading: _isSubmitting,
              onPressed: _selectedId == null ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 2,
            children: [
              Text(
                '$label:',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              Text(value, style: textTheme.bodyMedium),
            ],
          ),
        ),
        if (onTap != null)
          Icon(Icons.info_outline, size: 18, color: colorScheme.primary),
      ],
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }
}

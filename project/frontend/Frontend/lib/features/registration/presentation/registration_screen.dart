import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import '../../centres/presentation/centre_detail_sheet.dart';
import 'preacher_onboarding_sheet.dart';
import 'registration_controller.dart';

/// Multi-step Devotee Registration (and Rejected Resubmission) screen.
///
/// Preacher self-registration (`POST /registrations/preachers`, `x-proposed`)
/// is intentionally stubbed with a clear notice until Option A fields are
/// finalised with the backend team.
class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({
    super.key,
    this.isResubmitMode = false,
  });

  final bool isResubmitMode;

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _photoUrlController;

  @override
  void initState() {
    super.initState();
    final initial =
        ref.read(registrationControllerProvider(widget.isResubmitMode));
    _nameController = TextEditingController(text: initial.fullName);
    _emailController = TextEditingController(text: initial.email);
    _photoUrlController = TextEditingController(text: initial.profilePhotoUrl);
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }

  Future<void> _handleBackNavigation(
    RegistrationState state,
    RegistrationController controller,
  ) async {
    if (state.isSubmitting) return;
    if (controller.goBackStep()) return;

    if (state.isDirty) {
      final discard = await showAppConfirmationDialog(
        context: context,
        title: widget.isResubmitMode
            ? 'Discard updates?'
            : 'Discard registration?',
        message: 'Your entered details will be lost if you go back now.',
        confirmLabel: 'Discard',
        isDestructive: true,
      );
      if (!discard || !mounted) return;
    }

    if (mounted) {
      context.pop();
    }
  }

  void _showPreacherOnboarding() {
    showPreacherOnboardingSheet(context: context);
  }

  Future<void> _submitForm(RegistrationController controller) async {
    final success = await controller.submit();
    if (!success || !mounted) return;

    final updated =
        ref.read(registrationControllerProvider(widget.isResubmitMode));
    if (updated.needsOtpLogin) {
      context.go(
        '${AppRoutes.loginPath}?mobile=${updated.mobileDigits}&registered=true',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Registration submitted. Verify with login OTP to view your approval status.',
          ),
        ),
      );
      return;
    }

    context.go(AppRoutes.accountStatusPath);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isResubmitMode
              ? 'Registration resubmitted for preacher approval.'
              : 'Registration submitted for preacher approval.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = registrationControllerProvider(widget.isResubmitMode);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    ref.listen<RegistrationState>(provider, (prev, next) {
      if ((prev?.isResending ?? false) &&
          !next.isResending &&
          next.otpDigits.isEmpty &&
          _otpController.text.isNotEmpty) {
        _otpController.clear();
      }
      if ((prev?.otpSent ?? false) && !next.otpSent) {
        _otpController.clear();
      }
      if (!(prev?.hasPrefilledFromProfile ?? false) &&
          next.hasPrefilledFromProfile &&
          !next.isDirty) {
        _nameController.text = next.fullName;
        _emailController.text = next.email;
        _photoUrlController.text = next.profilePhotoUrl;
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackNavigation(state, controller);
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: Text(
            widget.isResubmitMode
                ? 'Update Registration'
                : 'Devotee Registration',
          ),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            onPressed: state.isSubmitting
                ? null
                : () => _handleBackNavigation(state, controller),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: ResponsiveConstrainedBox(
              maxWidth: AppBreakpoints.readableFormMaxWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RegistrationProgressHeader(state: state),
                  const SizedBox(height: AppSpacing.md),
                  if (state.generalError != null) ...[
                    _InlineAlertBanner(
                      message: state.generalError!,
                      isWarning: state.isOfflineError,
                      icon: state.isOfflineError
                          ? Icons.wifi_off_outlined
                          : Icons.error_outline,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ] else if (state.statusMessage != null) ...[
                    _InlineAlertBanner(
                      message: state.statusMessage!,
                      isSuccess: true,
                      icon: Icons.check_circle_outline,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppBentoCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: switch (state.step) {
                      RegistrationStep.mobileVerification =>
                        _MobileVerificationStep(
                          state: state,
                          mobileController: _mobileController,
                          otpController: _otpController,
                          onMobileChanged: controller.updateMobileDigits,
                          onOtpChanged: controller.updateOtpDigits,
                          onSendOtp: () => controller.requestRegistrationOtp(),
                          onResendOtp: () => controller
                              .requestRegistrationOtp(isResend: true),
                          onVerifyOtp: controller.verifyRegistrationOtp,
                          onChangeMobile: controller.resetMobileEntry,
                        ),
                      RegistrationStep.personalDetails => _PersonalDetailsStep(
                          state: state,
                          nameController: _nameController,
                          emailController: _emailController,
                          photoUrlController: _photoUrlController,
                          onNameChanged: controller.updateFullName,
                          onEmailChanged: controller.updateEmail,
                          onPhotoUrlChanged: controller.updateProfilePhotoUrl,
                          onNext: controller.goToCommunityDetails,
                        ),
                      RegistrationStep.communityDetails =>
                        _CommunityDetailsStep(
                          state: state,
                          isResubmitMode: widget.isResubmitMode,
                          onRetryOptions: controller.loadOptions,
                          onCentreChanged: controller.updateCentreId,
                          onGroupChanged: controller.updateGroupId,
                          onCounsellorChanged: controller.updateCounsellorId,
                          onResidenceChanged: controller.updateResidenceStatus,
                          onSubmit: () => _submitForm(controller),
                        ),
                    },
                  ),
                  if (state.step == RegistrationStep.mobileVerification &&
                      !widget.isResubmitMode) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xxs,
                      children: [
                        Text(
                          'Are you a preacher?',
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        TextButton(
                          onPressed: _showPreacherOnboarding,
                          child: const Text('Preacher registration'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegistrationProgressHeader extends StatelessWidget {
  const _RegistrationProgressHeader({required this.state});

  final RegistrationState state;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final accents = context.accentColors;
    final stepNum = state.currentStepNumber;
    final total = state.totalSteps;

    final (title, subtitle, accent, icon) = switch (state.step) {
      RegistrationStep.mobileVerification => (
          'Verify mobile number',
          'Confirm your +91 mobile number via a 6-digit OTP before creating your account.',
          accents.blue,
          Icons.sms_outlined,
        ),
      RegistrationStep.personalDetails => (
          'Personal details',
          'Enter your name and optional contact details. Member ID is generated automatically.',
          accents.purple,
          Icons.person_outline,
        ),
      RegistrationStep.communityDetails => (
          'Centre, group & counsellor',
          'Choose your VOICE centre, Sadhana group, counsellor (may be from any centre), and residence status.',
          accents.green,
          Icons.groups_outlined,
        ),
    };

    return AppBentoCard(
      accent: accent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: accent.tint,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: accent.foreground.withValues(alpha: 0.3),
                    width: AppBorder.hairline,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Icon(icon, size: 20, color: accent.foreground),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  label: 'Step $stepNum of $total',
                  child: Text(
                    'Step $stepNum of $total',
                    style: textTheme.labelSmall?.copyWith(
                      color: accent.foreground,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppProgressBar(
            progress: stepNum / total,
            color: accent.foreground,
            semanticLabel: 'Registration progress: step $stepNum of $total',
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            subtitle,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileVerificationStep extends StatelessWidget {
  const _MobileVerificationStep({
    required this.state,
    required this.mobileController,
    required this.otpController,
    required this.onMobileChanged,
    required this.onOtpChanged,
    required this.onSendOtp,
    required this.onResendOtp,
    required this.onVerifyOtp,
    required this.onChangeMobile,
  });

  final RegistrationState state;
  final TextEditingController mobileController;
  final TextEditingController otpController;
  final ValueChanged<String> onMobileChanged;
  final ValueChanged<String> onOtpChanged;
  final VoidCallback onSendOtp;
  final VoidCallback onResendOtp;
  final VoidCallback onVerifyOtp;
  final VoidCallback onChangeMobile;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    if (!state.otpSent) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: 'Mobile Number',
            controller: mobileController,
            isRequired: true,
            hintText: '9876543210',
            helperText: 'Mock OTP is 123456 • Valid for 5 minutes',
            errorText: state.fieldErrors['mobileNumber'],
            enabled: !state.isSubmitting,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            prefixIcon: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.sm,
                right: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '+91',
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  SizedBox(
                    height: 24,
                    child: VerticalDivider(color: colorScheme.outlineVariant),
                  ),
                ],
              ),
            ),
            onChanged: onMobileChanged,
            onFieldSubmitted: (_) => onSendOtp(),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppPrimaryButton(
            label: 'Send Verification OTP',
            icon: Icons.sms_outlined,
            isLoading: state.isSubmitting,
            onPressed: onSendOtp,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          children: [
            Text('+91 ${state.mobileDigits}', style: textTheme.titleMedium),
            TextButton(
              onPressed: state.isSubmitting ? null : onChangeMobile,
              child: const Text('Change'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppStatusChip(
          label: state.isOtpExpired
              ? 'OTP expired — resend to continue'
              : 'Expires in ${state.formattedOtpExpiry}',
          tone: state.isOtpExpired ? AppStatusTone.error : AppStatusTone.info,
          icon: state.isOtpExpired
              ? Icons.timer_off_outlined
              : Icons.timer_outlined,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: '6-digit OTP',
          controller: otpController,
          isRequired: true,
          hintText: '123456',
          helperText: 'Unlimited attempts before expiry.',
          errorText: state.fieldErrors['otp'],
          enabled: !state.isSubmitting,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onChanged: onOtpChanged,
          onFieldSubmitted: (_) => onVerifyOtp(),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: 'Verify & Continue',
          icon: Icons.arrow_forward,
          isLoading: state.isSubmitting,
          onPressed: state.isOtpExpired ? null : onVerifyOtp,
        ),
        const SizedBox(height: AppSpacing.xs),
        AppSecondaryButton(
          label: state.resendSecondsRemaining > 0
              ? 'Resend OTP in ${state.resendSecondsRemaining}s'
              : 'Resend OTP',
          icon: Icons.refresh,
          isLoading: state.isResending,
          onPressed: state.canResend ? onResendOtp : null,
        ),
      ],
    );
  }
}

class _PersonalDetailsStep extends StatelessWidget {
  const _PersonalDetailsStep({
    required this.state,
    required this.nameController,
    required this.emailController,
    required this.photoUrlController,
    required this.onNameChanged,
    required this.onEmailChanged,
    required this.onPhotoUrlChanged,
    required this.onNext,
  });

  final RegistrationState state;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController photoUrlController;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPhotoUrlChanged;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Full Name',
          controller: nameController,
          isRequired: true,
          hintText: 'Enter your full name',
          errorText: state.fieldErrors['fullName'],
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          onChanged: onNameChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Email Address (Optional)',
          controller: emailController,
          hintText: 'you@example.com',
          errorText: state.fieldErrors['email'],
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          onChanged: onEmailChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Profile Photo URL (Optional)',
          controller: photoUrlController,
          hintText: 'https://...',
          helperText:
              'Supports JPEG/PNG/WebP up to 5 MB via backend upload (picker TBD).',
          errorText: state.fieldErrors['profilePhotoUrl'],
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          onChanged: onPhotoUrlChanged,
          onFieldSubmitted: (_) => onNext(),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: 'Continue',
          icon: Icons.arrow_forward,
          onPressed: onNext,
        ),
      ],
    );
  }
}

class _CommunityDetailsStep extends StatelessWidget {
  const _CommunityDetailsStep({
    required this.state,
    required this.isResubmitMode,
    required this.onRetryOptions,
    required this.onCentreChanged,
    required this.onGroupChanged,
    required this.onCounsellorChanged,
    required this.onResidenceChanged,
    required this.onSubmit,
  });

  final RegistrationState state;
  final bool isResubmitMode;
  final VoidCallback onRetryOptions;
  final ValueChanged<String?> onCentreChanged;
  final ValueChanged<String?> onGroupChanged;
  final ValueChanged<String?> onCounsellorChanged;
  final ValueChanged<ResidenceStatus> onResidenceChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    if (state.isLoadingOptions && state.options == null) {
      return const AppSkeletonList(
        itemCount: 4,
        itemHeight: 56,
        semanticLabel: 'Loading registration options',
      );
    }

    if (state.optionsError != null && state.options == null) {
      return AppErrorState(
        message: state.optionsError!,
        isOffline: state.isOptionsOffline,
        onRetry: onRetryOptions,
      );
    }

    final options = state.options;
    if (options == null) {
      return AppErrorState(
        message: 'Unable to load centres and groups. Please try again.',
        onRetry: onRetryOptions,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LabeledDropdown<String>(
          label: 'VOICE Centre',
          isRequired: true,
          value: state.centreId,
          hint: 'Select your centre',
          errorText: state.fieldErrors['centreId'],
          items: [
            for (final centre in options.centres)
              DropdownMenuItem<String>(
                value: centre.id,
                child: Text(
                  centre.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: state.isSubmitting ? null : onCentreChanged,
        ),
        if (state.centreId != null && state.centreId!.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: Consumer(
              builder: (context, ref, _) => TextButton.icon(
                onPressed: () => showCentreDetailSheet(
                  context: context,
                  ref: ref,
                  centreId: state.centreId!,
                ),
                icon: const Icon(Icons.info_outline, size: 16),
                label: const Text('View centre details'),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        _LabeledDropdown<String>(
          label: 'Sadhana Group',
          isRequired: true,
          value: state.groupId,
          hint: 'Select your group',
          errorText: state.fieldErrors['groupId'],
          items: [
            for (final group in options.groups)
              DropdownMenuItem<String>(
                value: group.id,
                child: Text(
                  group.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: state.isSubmitting ? null : onGroupChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        _LabeledDropdown<String>(
          label: 'Counsellor',
          isRequired: true,
          value: state.counsellorId,
          hint: 'Select a counsellor',
          helperText: 'You may choose a preacher from any VOICE centre.',
          errorText: state.fieldErrors['counsellorId'],
          items: [
            for (final c in options.counsellors)
              DropdownMenuItem<String>(
                value: c.id,
                child: Text(
                  '${c.name} (${c.centreName})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: state.isSubmitting ? null : onCounsellorChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        _LabeledDropdown<ResidenceStatus>(
          label: 'Residence Status',
          isRequired: true,
          value: state.residenceStatus,
          hint: 'Select residence status',
          helperText: state.residenceStatus ==
                  ResidenceStatus.temporarilyInactive
              ? 'Temporarily Inactive pauses Seva allocation; Sadhana continues normally.'
              : null,
          errorText: state.fieldErrors['residenceStatus'],
          items: [
            for (final status in options.residenceStatuses)
              DropdownMenuItem<ResidenceStatus>(
                value: status,
                child: Text(
                  status.label,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: state.isSubmitting
              ? null
              : (value) {
                  if (value != null) onResidenceChanged(value);
                },
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: isResubmitMode
              ? 'Resubmit Registration'
              : 'Submit Registration',
          icon: Icons.send_outlined,
          isLoading: state.isSubmitting,
          onPressed: onSubmit,
        ),
      ],
    );
  }
}

class _LabeledDropdown<T> extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.isRequired,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
    this.helperText,
    this.errorText,
  });

  final String label;
  final bool isRequired;
  final T? value;
  final String hint;
  final String? helperText;
  final String? errorText;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
          child: Semantics(
            label: isRequired ? '$label, required' : label,
            child: ExcludeSemantics(
              child: Text(
                isRequired ? '$label *' : label,
                style: textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          hint: Text(hint),
          items: items,
          onChanged: onChanged,
          decoration: InputDecoration(
            helperText: helperText,
            errorText: errorText,
            constraints: const BoxConstraints(
              minHeight: AppTouchTargets.minSize,
            ),
          ),
        ),
      ],
    );
  }
}

class _InlineAlertBanner extends StatelessWidget {
  const _InlineAlertBanner({
    required this.message,
    required this.icon,
    this.isWarning = false,
    this.isSuccess = false,
  });

  final String message;
  final IconData icon;
  final bool isWarning;
  final bool isSuccess;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;

    final (bg, fg) = isSuccess
        ? (semanticColors.successContainer, semanticColors.onSuccessContainer)
        : isWarning
            ? (
                semanticColors.warningContainer,
                semanticColors.onWarningContainer,
              )
            : (colorScheme.errorContainer, colorScheme.onErrorContainer);

    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.cardSm),
          border: Border.all(
            color: fg.withValues(alpha: 0.28),
            width: AppBorder.hairline,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  message,
                  style: context.textTheme.bodyMedium?.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

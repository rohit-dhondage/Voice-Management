import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/widgets/widgets.dart';
import 'login_controller.dart';

/// Responsive, accessible 2-step Mobile OTP login screen.
///
/// Confirmed rules:
/// - Default Indian country code (`+91`) + 10-digit mobile number.
/// - 6-digit numeric OTP.
/// - 5-minute OTP expiry countdown, 45-second resend cooldown.
/// - Unlimited verification attempts (no lockout).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.initialMobileDigits,
    this.fromRegistration = false,
  });

  final String? initialMobileDigits;
  final bool fromRegistration;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _mobileFocusNode = FocusNode();
  final FocusNode _otpFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final initialMobile = widget.initialMobileDigits;
    if (initialMobile != null && initialMobile.isNotEmpty) {
      _mobileController.text = initialMobile;
      if (widget.fromRegistration) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref
              .read(loginControllerProvider.notifier)
              .startPostRegistrationOtpLogin(initialMobile);
        });
      }
    }
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    _mobileFocusNode.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _syncOtpFieldOnStepChange(LoginState? prev, LoginState next) {
    if (prev?.step != next.step) {
      if (next.step == LoginStep.otpVerification) {
        _otpController.text = next.otpDigits;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _otpFocusNode.requestFocus();
        });
      } else {
        _otpController.clear();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _mobileFocusNode.requestFocus();
        });
      }
    } else if (next.isResending == false &&
        (prev?.isResending ?? false) &&
        next.otpDigits.isEmpty &&
        _otpController.text.isNotEmpty) {
      _otpController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<LoginState>(loginControllerProvider, _syncOtpFieldOnStepChange);
    final state = ref.watch(loginControllerProvider);
    final controller = ref.read(loginControllerProvider.notifier);

    final isOtpStep = state.step == LoginStep.otpVerification;

    return PopScope(
      canPop: !isOtpStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isOtpStep) {
          controller.changeMobileNumber();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: Text(isOtpStep ? 'Verify OTP' : 'Sign In'),
          leading: isOtpStep
              ? IconButton(
                  tooltip: 'Change mobile number',
                  icon: const Icon(Icons.arrow_back),
                  onPressed:
                      state.isSubmitting ? null : controller.changeMobileNumber,
                )
              : null,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: ResponsiveConstrainedBox(
              maxWidth: AppBreakpoints.readableFormMaxWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LoginStepHeader(step: state.step),
                  const SizedBox(height: AppSpacing.md),
                  if (state.generalError != null) ...[
                    _FeedbackBanner(
                      message: state.generalError!,
                      tone: state.isOfflineError
                          ? AppStatusTone.warning
                          : AppStatusTone.error,
                      icon: state.isOfflineError
                          ? Icons.wifi_off_outlined
                          : Icons.error_outline,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ] else if (state.statusMessage != null) ...[
                    _FeedbackBanner(
                      message: state.statusMessage!,
                      tone: AppStatusTone.success,
                      icon: Icons.mark_email_read_outlined,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppBentoCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: isOtpStep
                        ? _OtpVerificationStep(
                            state: state,
                            otpController: _otpController,
                            otpFocusNode: _otpFocusNode,
                            onOtpChanged: controller.updateOtpDigits,
                            onVerify: controller.verifyAndSignIn,
                            onResend: () =>
                                controller.requestOtp(isResend: true),
                            onChangeMobile: controller.changeMobileNumber,
                          )
                        : _MobileEntryStep(
                            state: state,
                            mobileController: _mobileController,
                            mobileFocusNode: _mobileFocusNode,
                            onMobileChanged: controller.updateMobileDigits,
                            onSendOtp: controller.requestOtp,
                          ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.xxs,
                    children: [
                      Text(
                        'New to VOICE?',
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      TextButton(
                        onPressed: state.isSubmitting
                            ? null
                            : () => context.pushNamed(AppRoutes.registerName),
                        child: const Text('Register as Devotee'),
                      ),
                    ],
                  ),
                  if (kDebugMode && AppEnv.useMock) ...[
                    const SizedBox(height: AppSpacing.md),
                    const _MockCredentialsCard(),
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

class _LoginStepHeader extends StatelessWidget {
  const _LoginStepHeader({required this.step});

  final LoginStep step;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final accents = context.accentColors;
    final isOtpStep = step == LoginStep.otpVerification;
    final progress = isOtpStep ? 1.0 : 0.5;
    final accent = isOtpStep ? accents.purple : accents.blue;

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
                  child: Icon(
                    isOtpStep
                        ? Icons.verified_user_outlined
                        : Icons.self_improvement_outlined,
                    size: 20,
                    color: accent.foreground,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Semantics(
                  label: isOtpStep ? 'Step 2 of 2' : 'Step 1 of 2',
                  child: Text(
                    isOtpStep ? 'Step 2 of 2' : 'Step 1 of 2',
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
            progress: progress,
            color: accent.foreground,
            semanticLabel: isOtpStep
                ? 'Login progress: step 2 of 2'
                : 'Login progress: step 1 of 2',
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            isOtpStep ? 'Enter verification code' : 'VOICE Sadhana Tracker',
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            isOtpStep
                ? 'Enter the 6-digit OTP sent via SMS to verify your identity.'
                : 'Sign in with your registered Indian mobile number using a one-time password.',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileEntryStep extends StatelessWidget {
  const _MobileEntryStep({
    required this.state,
    required this.mobileController,
    required this.mobileFocusNode,
    required this.onMobileChanged,
    required this.onSendOtp,
  });

  final LoginState state;
  final TextEditingController mobileController;
  final FocusNode mobileFocusNode;
  final ValueChanged<String> onMobileChanged;
  final VoidCallback onSendOtp;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Mobile Number',
          controller: mobileController,
          focusNode: mobileFocusNode,
          isRequired: true,
          hintText: '9876543210',
          helperText: 'OTP is valid for 5 minutes',
          errorText: state.mobileError,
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
          label: 'Send OTP',
          icon: Icons.sms_outlined,
          isLoading: state.isSubmitting,
          onPressed: onSendOtp,
        ),
      ],
    );
  }
}

class _OtpVerificationStep extends StatelessWidget {
  const _OtpVerificationStep({
    required this.state,
    required this.otpController,
    required this.otpFocusNode,
    required this.onOtpChanged,
    required this.onVerify,
    required this.onResend,
    required this.onChangeMobile,
  });

  final LoginState state;
  final TextEditingController otpController;
  final FocusNode otpFocusNode;
  final ValueChanged<String> onOtpChanged;
  final VoidCallback onVerify;
  final VoidCallback onResend;
  final VoidCallback onChangeMobile;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xxs,
          children: [
            Text(
              '+91 ${state.mobileDigits}',
              style: textTheme.titleMedium,
            ),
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
          tone: state.isOtpExpired
              ? AppStatusTone.error
              : AppStatusTone.info,
          icon: state.isOtpExpired
              ? Icons.timer_off_outlined
              : Icons.timer_outlined,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: '6-digit OTP',
          controller: otpController,
          focusNode: otpFocusNode,
          isRequired: true,
          hintText: '123456',
          helperText: 'You may retry as many times as needed before expiry.',
          errorText: state.otpError,
          enabled: !state.isSubmitting,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onChanged: onOtpChanged,
          onFieldSubmitted: (_) => onVerify(),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: 'Verify & Sign In',
          icon: Icons.verified_user_outlined,
          isLoading: state.isSubmitting,
          onPressed: state.isOtpExpired ? null : onVerify,
        ),
        const SizedBox(height: AppSpacing.xs),
        AppSecondaryButton(
          label: state.resendSecondsRemaining > 0
              ? 'Resend OTP in ${state.resendSecondsRemaining}s'
              : 'Resend OTP',
          icon: Icons.refresh,
          isLoading: state.isResending,
          onPressed: state.canResend ? onResend : null,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Sending to ${state.fullMobileNumber}',
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.tone,
    required this.icon,
  });

  final String message;
  final AppStatusTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final semanticColors = context.semanticColors;

    final (bg, fg) = switch (tone) {
      AppStatusTone.success => (
          semanticColors.successContainer,
          semanticColors.onSuccessContainer,
        ),
      AppStatusTone.warning => (
          semanticColors.warningContainer,
          semanticColors.onWarningContainer,
        ),
      AppStatusTone.error => (
          colorScheme.errorContainer,
          colorScheme.onErrorContainer,
        ),
      _ => (
          semanticColors.infoContainer,
          semanticColors.onInfoContainer,
        ),
    };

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

/// Helpful dev-only note showing mock test mobile numbers and OTP so every
/// role/state/error path can be tested cleanly on the emulator.
class _MockCredentialsCard extends StatelessWidget {
  const _MockCredentialsCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return AppBentoCard(
      radius: AppRadius.cardSm,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppStatusChip(
            label: 'Mock Auth Mode',
            tone: AppStatusTone.neutral,
            icon: Icons.science_outlined,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'OTP: 123456 (any other 6 digits tests wrong-OTP retry)',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '9876543210 Devotee • 9876543211 Preacher • 9876543212 IM\n'
            '9876543213 Pending • 9876543214 Rejected\n'
            '8888888888 Rate limit (429) • 9999999999 Offline',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

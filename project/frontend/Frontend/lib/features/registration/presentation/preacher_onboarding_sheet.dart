import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/data/auth_dtos.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/auth_models.dart';
import '../data/registration_dtos.dart';
import '../data/registration_repository.dart';
import '../domain/registration_models.dart';

/// Opens the OTP-verified Preacher self-registration sheet backed by
/// `GET /registrations/options` and `POST /registrations/preachers`.
Future<void> showPreacherOnboardingSheet({
  required BuildContext context,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => const _PreacherOnboardingSheet(),
  );
}

class _PreacherOnboardingSheet extends ConsumerStatefulWidget {
  const _PreacherOnboardingSheet();

  @override
  ConsumerState<_PreacherOnboardingSheet> createState() =>
      _PreacherOnboardingSheetState();
}

class _PreacherOnboardingSheetState
    extends ConsumerState<_PreacherOnboardingSheet> {
  final _mobileController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  List<CentreOption> _centres = const <CentreOption>[];
  String? _selectedCentreId;
  String? _verificationToken;
  bool _otpSent = false;
  bool _loadingOptions = true;
  bool _submitting = false;
  String? _error;
  RegistrationStatusRecord? _submitted;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_loadOptions);
  }

  @override
  void dispose() {
    _mobileController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final res = await ref.read(registrationRepositoryProvider).fetchOptions();
    if (!mounted) return;
    setState(() {
      _loadingOptions = false;
      switch (res) {
        case RegistrationSuccess(:final value):
          _centres = value.centres;
          if (_centres.isNotEmpty) _selectedCentreId = _centres.first.id;
        case RegistrationError(:final failure):
          _error = failure.message;
      }
    });
  }

  String get _fullMobile => '+91${_mobileController.text.trim()}';

  Future<void> _sendOtp() async {
    if (_mobileController.text.trim().length != 10) {
      setState(() => _error = 'Enter a valid 10-digit mobile number.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await ref.read(authRepositoryProvider).requestOtp(
          OtpRequestDto(
            mobileNumber: _fullMobile,
            purpose: OtpPurpose.registration,
          ),
        );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      switch (res) {
        case AuthSuccess():
          _otpSent = true;
        case AuthError(:final failure):
          _error = failure.message;
      }
    });
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      setState(() => _error = 'Enter the 6-digit OTP.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final res = await ref.read(authRepositoryProvider).verifyOtp(
          OtpVerifyRequestDto(
            mobileNumber: _fullMobile,
            otp: otp,
            purpose: OtpPurpose.registration,
          ),
        );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      switch (res) {
        case AuthSuccess(:final value):
          _verificationToken = value.verificationToken;
        case AuthError(:final failure):
          _error = failure.message;
      }
    });
  }

  Future<void> _submit() async {
    if (_verificationToken == null) {
      setState(() => _error = 'Verify your mobile number first.');
      return;
    }
    final name = _nameController.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Enter your full name.');
      return;
    }
    final centreId = _selectedCentreId;
    if (centreId == null || centreId.isEmpty) {
      setState(() => _error = 'Select your VOICE centre.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    final email = _emailController.text.trim();
    final res =
        await ref.read(registrationRepositoryProvider).submitPreacherOnboarding(
              PreacherOnboardingRequestDto(
                verificationToken: _verificationToken!,
                fullName: name,
                email: email.isEmpty ? null : email,
                centreId: centreId,
              ),
            );
    if (!mounted) return;
    setState(() => _submitting = false);
    switch (res) {
      case RegistrationSuccess(:final value):
        setState(() => _submitted = value);
        if (AppEnv.useMock) {
          final centreName = _centres
                  .where((c) => c.id == centreId)
                  .map((c) => c.name)
                  .firstOrNull ??
              '';
          ref.read(sessionControllerProvider.notifier).completeSignIn(
                user: SessionUser(
                  id: value.id,
                  uniqueId: 'Pending ID',
                  fullName: name,
                  role: UserRole.preacher,
                  accountStatus: AccountStatus.pendingApproval,
                  residenceStatus: ResidenceStatus.activeResident,
                  centreName: centreName,
                  groupName: '',
                ),
                accessToken: 'mock-pending-token',
                refreshToken: 'mock-pending-refresh',
              );
        }
      case RegistrationError(:final failure):
        setState(() => _error = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md + bottomInset,
      ),
      child: SingleChildScrollView(
        child: !FeatureFlags.preacherOnboarding
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Preacher Registration', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    'Preacher onboarding is currently disabled by feature flag.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppSecondaryButton(
                    label: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              )
            : _submitted != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppStatusChip(
                        label: 'Pending Approval',
                        tone: AppStatusTone.warning,
                        icon: Icons.hourglass_top_outlined,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Preacher Onboarding Submitted',
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Your onboarding request is pending approval. First '
                        'preacher of a new centre is approved by the developer; '
                        'subsequent preachers are approved by that centre’s '
                        'first preacher.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppPrimaryButton(
                        label: 'Done',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Preacher Registration', style: textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Self-register with OTP-verified mobile. Requires '
                        'approval before activation.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (_error != null) ...[
                        Text(
                          _error!,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      if (_verificationToken == null) ...[
                        AppTextField(
                          controller: _mobileController,
                          label: 'Mobile Number (+91)',
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          enabled: !_otpSent && !_submitting,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        if (!_otpSent)
                          AppPrimaryButton(
                            label: 'Send OTP',
                            isLoading: _submitting,
                            onPressed: _sendOtp,
                          )
                        else ...[
                          AppTextField(
                            controller: _otpController,
                            label: '6-digit OTP',
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          AppPrimaryButton(
                            label: 'Verify OTP',
                            isLoading: _submitting,
                            onPressed: _verifyOtp,
                          ),
                        ],
                      ] else ...[
                        const AppStatusChip(
                          label: 'Mobile Verified',
                          tone: AppStatusTone.success,
                          icon: Icons.verified_outlined,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppTextField(
                          controller: _nameController,
                          label: 'Full Name',
                          isRequired: true,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        AppTextField(
                          controller: _emailController,
                          label: 'Email (Optional)',
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        if (_loadingOptions)
                          const LinearProgressIndicator()
                        else if (_centres.isNotEmpty)
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCentreId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'VOICE Centre *',
                            ),
                            items: [
                              for (final c in _centres)
                                DropdownMenuItem(
                                  value: c.id,
                                  child: Text(c.name),
                                ),
                            ],
                            onChanged: (v) =>
                                setState(() => _selectedCentreId = v),
                          ),
                        const SizedBox(height: AppSpacing.md),
                        AppPrimaryButton(
                          label: 'Submit Preacher Registration',
                          isLoading: _submitting,
                          onPressed: _submit,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      AppSecondaryButton(
                        label: 'Cancel',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
      ),
    );
  }
}

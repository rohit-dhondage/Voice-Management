import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../../auth/data/auth_dtos.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/auth_models.dart';
import '../../users/data/user_repository.dart';
import '../../users/domain/user_models.dart';
import '../data/registration_dtos.dart';
import '../data/registration_repository.dart';
import '../domain/registration_models.dart';

/// Controls whether registration creates an immediate mock pending session
/// (`USE_MOCK=true`) or routes through the real OTP login flow (`USE_MOCK=false`)
/// after `POST /registrations/devotees` returns `201 RegistrationStatusData`.
final useMockRegistrationSessionProvider =
    Provider<bool>((ref) => AppEnv.useMock);

enum RegistrationStep {
  mobileVerification,
  personalDetails,
  communityDetails,
}

class RegistrationState {
  const RegistrationState({
    this.isResubmitMode = false,
    this.step = RegistrationStep.mobileVerification,
    this.mobileDigits = '',
    this.otpDigits = '',
    this.otpSent = false,
    this.verificationToken,
    this.otpExpiresAt,
    this.otpSecondsRemaining = 0,
    this.resendSecondsRemaining = 0,
    this.fullName = '',
    this.email = '',
    this.centreId,
    this.groupId,
    this.counsellorId,
    this.residenceStatus = ResidenceStatus.activeResident,
    this.profilePhotoUrl = '',
    this.options,
    this.isLoadingOptions = false,
    this.optionsError,
    this.isOptionsOffline = false,
    this.isSubmitting = false,
    this.isResending = false,
    this.isDirty = false,
    this.generalError,
    this.isOfflineError = false,
    this.statusMessage,
    this.fieldErrors = const <String, String>{},
    this.submittedRecord,
    this.needsOtpLogin = false,
    this.hasPrefilledFromProfile = false,
  });

  final bool isResubmitMode;
  final RegistrationStep step;

  // Step 1: Mobile OTP
  final String mobileDigits;
  final String otpDigits;
  final bool otpSent;
  final String? verificationToken;
  final DateTime? otpExpiresAt;
  final int otpSecondsRemaining;
  final int resendSecondsRemaining;

  // Step 2: Personal details
  final String fullName;
  final String email;
  final String profilePhotoUrl;

  // Step 3: Community details
  final String? centreId;
  final String? groupId;
  final String? counsellorId;
  final ResidenceStatus residenceStatus;

  // Options loading
  final RegistrationOptions? options;
  final bool isLoadingOptions;
  final String? optionsError;
  final bool isOptionsOffline;

  // Action state
  final bool isSubmitting;
  final bool isResending;
  final bool isDirty;
  final String? generalError;
  final bool isOfflineError;
  final String? statusMessage;
  final Map<String, String> fieldErrors;
  final RegistrationStatusRecord? submittedRecord;

  /// `true` after a real (`!useMockRegistrationSession`) `POST /registrations/devotees`
  /// succeeds so the screen sends the user through OTP login (`purpose: LOGIN`).
  final bool needsOtpLogin;

  /// `true` once `GET /users/me` successfully pre-filled a rejected resubmission.
  final bool hasPrefilledFromProfile;

  String get fullMobileNumber => '+91$mobileDigits';

  bool get isOtpExpired =>
      otpSent && otpExpiresAt != null && otpSecondsRemaining <= 0;

  bool get canResend =>
      otpSent && !isResending && !isSubmitting && resendSecondsRemaining <= 0;

  int get totalSteps => isResubmitMode ? 2 : 3;

  int get currentStepNumber {
    if (isResubmitMode) {
      return step == RegistrationStep.personalDetails ? 1 : 2;
    }
    return switch (step) {
      RegistrationStep.mobileVerification => 1,
      RegistrationStep.personalDetails => 2,
      RegistrationStep.communityDetails => 3,
    };
  }

  String get formattedOtpExpiry {
    final total = otpSecondsRemaining.clamp(0, 3600);
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  RegistrationState copyWith({
    bool? isResubmitMode,
    RegistrationStep? step,
    String? mobileDigits,
    String? otpDigits,
    bool? otpSent,
    String? verificationToken,
    bool clearVerificationToken = false,
    DateTime? otpExpiresAt,
    bool clearOtpExpiresAt = false,
    int? otpSecondsRemaining,
    int? resendSecondsRemaining,
    String? fullName,
    String? email,
    String? profilePhotoUrl,
    String? centreId,
    String? groupId,
    String? counsellorId,
    ResidenceStatus? residenceStatus,
    RegistrationOptions? options,
    bool? isLoadingOptions,
    String? optionsError,
    bool clearOptionsError = false,
    bool? isOptionsOffline,
    bool? isSubmitting,
    bool? isResending,
    bool? isDirty,
    String? generalError,
    bool clearGeneralError = false,
    bool? isOfflineError,
    String? statusMessage,
    bool clearStatusMessage = false,
    Map<String, String>? fieldErrors,
    RegistrationStatusRecord? submittedRecord,
    bool? needsOtpLogin,
    bool? hasPrefilledFromProfile,
  }) {
    return RegistrationState(
      isResubmitMode: isResubmitMode ?? this.isResubmitMode,
      step: step ?? this.step,
      mobileDigits: mobileDigits ?? this.mobileDigits,
      otpDigits: otpDigits ?? this.otpDigits,
      otpSent: otpSent ?? this.otpSent,
      verificationToken: clearVerificationToken
          ? null
          : (verificationToken ?? this.verificationToken),
      otpExpiresAt:
          clearOtpExpiresAt ? null : (otpExpiresAt ?? this.otpExpiresAt),
      otpSecondsRemaining: otpSecondsRemaining ?? this.otpSecondsRemaining,
      resendSecondsRemaining:
          resendSecondsRemaining ?? this.resendSecondsRemaining,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      centreId: centreId ?? this.centreId,
      groupId: groupId ?? this.groupId,
      counsellorId: counsellorId ?? this.counsellorId,
      residenceStatus: residenceStatus ?? this.residenceStatus,
      options: options ?? this.options,
      isLoadingOptions: isLoadingOptions ?? this.isLoadingOptions,
      optionsError:
          clearOptionsError ? null : (optionsError ?? this.optionsError),
      isOptionsOffline: isOptionsOffline ?? this.isOptionsOffline,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isResending: isResending ?? this.isResending,
      isDirty: isDirty ?? this.isDirty,
      generalError:
          clearGeneralError ? null : (generalError ?? this.generalError),
      isOfflineError: isOfflineError ?? this.isOfflineError,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
      fieldErrors: fieldErrors ?? this.fieldErrors,
      submittedRecord: submittedRecord ?? this.submittedRecord,
      needsOtpLogin: needsOtpLogin ?? this.needsOtpLogin,
      hasPrefilledFromProfile:
          hasPrefilledFromProfile ?? this.hasPrefilledFromProfile,
    );
  }
}

class RegistrationController
    extends AutoDisposeFamilyNotifier<RegistrationState, bool> {
  Timer? _countdownTimer;

  @override
  RegistrationState build(bool isResubmitMode) {
    ref.onDispose(_cancelTimer);

    if (isResubmitMode) {
      final draft = ref.read(registrationRepositoryProvider).getCurrentDraft();
      Future<void>.microtask(loadOptions);
      Future<void>.microtask(_prefillFromProfile);
      return RegistrationState(
        isResubmitMode: true,
        step: RegistrationStep.personalDetails,
        fullName: draft.fullName,
        email: draft.email,
        centreId: draft.centreId,
        groupId: draft.groupId,
        counsellorId: draft.counsellorId,
        residenceStatus: draft.residenceStatus,
        profilePhotoUrl: draft.profilePhotoUrl ?? '',
      );
    }

    return const RegistrationState();
  }

  /// Pre-fills the resubmit form from `GET /users/me` when available for a
  /// `REJECTED` applicant. Silently keeps the local draft fallback on 403/error.
  Future<void> _prefillFromProfile() async {
    final session = ref.read(sessionControllerProvider);
    if (session is! AuthenticatedSession) return;

    final result = await ref.read(userRepositoryProvider).fetchMe();
    if (state.isDirty) return;

    if (result case UserSuccess<ApiUserProfile>(:final value)) {
      if (value.accountStatus != AccountStatus.rejected.apiValue) return;
      state = state.copyWith(
        fullName: value.fullName.isNotEmpty ? value.fullName : state.fullName,
        email: value.email ?? state.email,
        centreId: value.centre?.id ?? state.centreId,
        groupId: value.group?.id ?? state.groupId,
        counsellorId: value.counsellor?.id ?? state.counsellorId,
        residenceStatus: ResidenceStatus.fromApi(value.residenceStatus),
        profilePhotoUrl: value.profilePhotoUrl ?? state.profilePhotoUrl,
        hasPrefilledFromProfile: true,
      );
    }
  }

  void _cancelTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  void _startTimer({
    required DateTime expiresAt,
    required int resendAfterSeconds,
  }) {
    _cancelTimer();

    final initialExpiry = expiresAt
        .toUtc()
        .difference(DateTime.now().toUtc())
        .inSeconds
        .clamp(0, 3600);

    state = state.copyWith(
      otpExpiresAt: expiresAt,
      otpSecondsRemaining: initialExpiry,
      resendSecondsRemaining: resendAfterSeconds.clamp(0, 600),
    );

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final expiry = state.otpExpiresAt;
      if (expiry == null) {
        _cancelTimer();
        return;
      }

      final nextOtp = expiry
          .toUtc()
          .difference(DateTime.now().toUtc())
          .inSeconds
          .clamp(0, 3600);
      final nextResend = (state.resendSecondsRemaining - 1).clamp(0, 600);

      state = state.copyWith(
        otpSecondsRemaining: nextOtp,
        resendSecondsRemaining: nextResend,
      );

      if (nextOtp == 0 && nextResend == 0) {
        _cancelTimer();
      }
    });
  }

  Map<String, String> _withoutFieldError(String key) {
    if (!state.fieldErrors.containsKey(key)) return state.fieldErrors;
    return Map<String, String>.from(state.fieldErrors)..remove(key);
  }

  void updateMobileDigits(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    state = state.copyWith(
      mobileDigits: digits,
      isDirty: true,
      clearGeneralError: true,
      isOfflineError: false,
      fieldErrors: _withoutFieldError('mobileNumber'),
    );
  }

  void updateOtpDigits(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    state = state.copyWith(
      otpDigits: digits,
      clearGeneralError: true,
      isOfflineError: false,
      fieldErrors: _withoutFieldError('otp'),
    );
  }

  void resetMobileEntry() {
    _cancelTimer();
    state = state.copyWith(
      otpSent: false,
      otpDigits: '',
      clearVerificationToken: true,
      clearOtpExpiresAt: true,
      otpSecondsRemaining: 0,
      resendSecondsRemaining: 0,
      clearStatusMessage: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('otp'),
    );
  }

  void updateFullName(String value) {
    state = state.copyWith(
      fullName: value,
      isDirty: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('fullName'),
    );
  }

  void updateEmail(String value) {
    state = state.copyWith(
      email: value,
      isDirty: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('email'),
    );
  }

  void updateProfilePhotoUrl(String value) {
    state = state.copyWith(
      profilePhotoUrl: value,
      isDirty: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('profilePhotoUrl'),
    );
  }

  void updateCentreId(String? value) {
    state = state.copyWith(
      centreId: value,
      isDirty: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('centreId'),
    );
  }

  void updateGroupId(String? value) {
    state = state.copyWith(
      groupId: value,
      isDirty: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('groupId'),
    );
  }

  void updateCounsellorId(String? value) {
    state = state.copyWith(
      counsellorId: value,
      isDirty: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('counsellorId'),
    );
  }

  void updateResidenceStatus(ResidenceStatus value) {
    state = state.copyWith(
      residenceStatus: value,
      isDirty: true,
      clearGeneralError: true,
      fieldErrors: _withoutFieldError('residenceStatus'),
    );
  }

  Future<void> requestRegistrationOtp({bool isResend = false}) async {
    if (state.isSubmitting || state.isResending) return;
    if (isResend && !state.canResend) return;

    final mobile = state.mobileDigits.trim();
    if (mobile.length != 10) {
      state = state.copyWith(
        fieldErrors: <String, String>{
          ...state.fieldErrors,
          'mobileNumber': 'Enter your 10-digit mobile number.',
        },
      );
      return;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile)) {
      state = state.copyWith(
        fieldErrors: <String, String>{
          ...state.fieldErrors,
          'mobileNumber': 'Enter a valid Indian mobile number starting with 6–9.',
        },
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: !isResend,
      isResending: isResend,
      clearGeneralError: true,
      clearStatusMessage: true,
      isOfflineError: false,
      fieldErrors: const <String, String>{},
    );

    final result = await ref.read(authRepositoryProvider).requestOtp(
          OtpRequestDto(
            mobileNumber: '+91$mobile',
            purpose: OtpPurpose.registration,
          ),
        );

    switch (result) {
      case AuthSuccess(:final value):
        state = state.copyWith(
          otpSent: true,
          otpDigits: isResend ? '' : state.otpDigits,
          isSubmitting: false,
          isResending: false,
          statusMessage: isResend
              ? 'A new 6-digit OTP has been sent to +91 $mobile.'
              : 'A 6-digit OTP has been sent to +91 $mobile.',
        );
        _startTimer(
          expiresAt: value.expiresAt,
          resendAfterSeconds: value.resendAfterSeconds,
        );
      case AuthError(:final failure):
        final retryAfter =
            failure is RateLimitFailure ? failure.retryAfterSeconds : null;
        if (retryAfter != null && retryAfter > 0) {
          final expiry = state.otpExpiresAt ?? DateTime.now().toUtc();
          _startTimer(
            expiresAt: expiry,
            resendAfterSeconds: retryAfter,
          );
        }
        state = state.copyWith(
          isSubmitting: false,
          isResending: false,
          fieldErrors: failure.fieldErrors,
          generalError: failure.fieldErrors.isNotEmpty ? null : failure.message,
          isOfflineError: failure.isOffline,
        );
    }
  }

  Future<void> verifyRegistrationOtp() async {
    if (state.isSubmitting || state.isResending) return;

    if (state.isOtpExpired) {
      state = state.copyWith(
        fieldErrors: <String, String>{
          ...state.fieldErrors,
          'otp': 'This OTP has expired. Tap Resend OTP to continue.',
        },
      );
      return;
    }

    final otp = state.otpDigits.trim();
    if (otp.length != 6) {
      state = state.copyWith(
        fieldErrors: <String, String>{
          ...state.fieldErrors,
          'otp': 'Enter the 6-digit OTP sent to your mobile number.',
        },
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearGeneralError: true,
      clearStatusMessage: true,
      isOfflineError: false,
      fieldErrors: const <String, String>{},
    );

    final result = await ref.read(authRepositoryProvider).verifyOtp(
          OtpVerifyRequestDto(
            mobileNumber: state.fullMobileNumber,
            otp: otp,
            purpose: OtpPurpose.registration,
          ),
        );

    switch (result) {
      case AuthSuccess(:final value):
        _cancelTimer();
        state = state.copyWith(
          isSubmitting: false,
          verificationToken: value.verificationToken,
          step: RegistrationStep.personalDetails,
        );
      case AuthError(:final failure):
        state = state.copyWith(
          isSubmitting: false,
          fieldErrors: failure.fieldErrors,
          generalError: failure.fieldErrors.isNotEmpty ? null : failure.message,
          isOfflineError: failure.isOffline,
        );
    }
  }

  Future<void> loadOptions() async {
    if (state.isLoadingOptions) return;

    state = state.copyWith(
      isLoadingOptions: true,
      clearOptionsError: true,
      isOptionsOffline: false,
    );

    final result =
        await ref.read(registrationRepositoryProvider).fetchOptions();

    switch (result) {
      case RegistrationSuccess(:final value):
        state = state.copyWith(
          options: value,
          isLoadingOptions: false,
        );
      case RegistrationError(:final failure):
        state = state.copyWith(
          isLoadingOptions: false,
          optionsError: failure.message,
          isOptionsOffline: failure.isOffline,
        );
    }
  }

  void goToCommunityDetails() {
    final errors = <String, String>{};
    final name = state.fullName.trim();
    final email = state.email.trim();

    if (name.length < 2) {
      errors['fullName'] = 'Enter your full name (at least 2 characters).';
    }
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      errors['email'] = 'Enter a valid email address or leave this blank.';
    }

    if (errors.isNotEmpty) {
      state = state.copyWith(fieldErrors: errors);
      return;
    }

    state = state.copyWith(
      step: RegistrationStep.communityDetails,
      clearGeneralError: true,
      fieldErrors: const <String, String>{},
    );

    if (state.options == null) {
      loadOptions();
    }
  }

  bool goBackStep() {
    if (state.step == RegistrationStep.communityDetails) {
      state = state.copyWith(
        step: RegistrationStep.personalDetails,
        clearGeneralError: true,
      );
      return true;
    }
    if (state.step == RegistrationStep.personalDetails && !state.isResubmitMode) {
      state = state.copyWith(
        step: RegistrationStep.mobileVerification,
        clearGeneralError: true,
      );
      return true;
    }
    return false;
  }

  Future<bool> submit() async {
    if (state.isSubmitting) return false;

    final errors = <String, String>{};
    if (state.fullName.trim().length < 2) {
      errors['fullName'] = 'Enter your full name.';
    }
    if (state.centreId == null || state.centreId!.isEmpty) {
      errors['centreId'] = 'Select your VOICE centre.';
    }
    if (state.groupId == null || state.groupId!.isEmpty) {
      errors['groupId'] = 'Select your Sadhana group.';
    }
    if (state.counsellorId == null || state.counsellorId!.isEmpty) {
      errors['counsellorId'] = 'Select your counsellor.';
    }

    if (errors.isNotEmpty) {
      state = state.copyWith(fieldErrors: errors);
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearGeneralError: true,
      isOfflineError: false,
      fieldErrors: const <String, String>{},
    );

    final repo = ref.read(registrationRepositoryProvider);
    final email = state.email.trim().isEmpty ? null : state.email.trim();
    final photo = state.profilePhotoUrl.trim().isEmpty
        ? null
        : state.profilePhotoUrl.trim();

    final RegistrationResult<RegistrationStatusRecord> result;
    if (state.isResubmitMode) {
      result = await repo.resubmit(
        DevoteeRegistrationResubmitRequestDto(
          fullName: state.fullName.trim(),
          email: email,
          centreId: state.centreId!,
          groupId: state.groupId!,
          counsellorId: state.counsellorId!,
          residenceStatus: state.residenceStatus,
          profilePhotoUrl: photo,
        ),
      );
    } else {
      final token = state.verificationToken;
      if (token == null || token.isEmpty) {
        state = state.copyWith(
          isSubmitting: false,
          step: RegistrationStep.mobileVerification,
          generalError:
              'Please verify your mobile number with OTP before submitting.',
        );
        return false;
      }

      result = await repo.submitDevotee(
        DevoteeRegistrationRequestDto(
          verificationToken: token,
          fullName: state.fullName.trim(),
          email: email,
          centreId: state.centreId!,
          groupId: state.groupId!,
          counsellorId: state.counsellorId!,
          residenceStatus: state.residenceStatus,
          profilePhotoUrl: photo,
        ),
      );
    }

    switch (result) {
      case RegistrationSuccess(:final value):
        final options = state.options;
        final centreName = options?.centres
                .where((c) => c.id == state.centreId)
                .map((c) => c.name)
                .firstOrNull ??
            '';
        final groupName = options?.groups
                .where((g) => g.id == state.groupId)
                .map((g) => g.name)
                .firstOrNull ??
            '';

        final useMockSession =
            ref.read(useMockRegistrationSessionProvider);
        final shouldRouteToOtpLogin =
            !state.isResubmitMode && !useMockSession;

        state = state.copyWith(
          isSubmitting: false,
          isDirty: false,
          submittedRecord: value,
          needsOtpLogin: shouldRouteToOtpLogin,
        );

        // `POST /registrations/devotees` returns `201 RegistrationStatusData`
        // with no token. In mock mode, transition straight to a mock pending
        // session (also keeps mock resubmit synced). In real (Dio) mode, route
        // new registrations through OTP login (`purpose: LOGIN`) to obtain a
        // limited token before showing `/account-status`.
        if (useMockSession) {
          ref.read(sessionControllerProvider.notifier).completeSignIn(
                user: SessionUser(
                  id: value.id,
                  uniqueId: 'Pending ID',
                  fullName: state.fullName.trim(),
                  role: UserRole.devotee,
                  accountStatus: AccountStatus.pendingApproval,
                  residenceStatus: state.residenceStatus,
                  centreName: centreName,
                  groupName: groupName,
                ),
                accessToken: 'mock-pending-token',
                refreshToken: 'mock-pending-refresh',
              );
        }
        return true;

      case RegistrationError(:final failure):
        state = state.copyWith(
          isSubmitting: false,
          fieldErrors: failure.fieldErrors,
          generalError: failure.fieldErrors.isNotEmpty ? null : failure.message,
          isOfflineError: failure.isOffline,
        );
        return false;
    }
  }
}

final registrationControllerProvider = AutoDisposeNotifierProviderFamily<
    RegistrationController, RegistrationState, bool>(
  RegistrationController.new,
);

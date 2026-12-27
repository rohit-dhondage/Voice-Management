import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_failure.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/session/session_models.dart';
import '../data/auth_dtos.dart';
import '../data/auth_repository.dart';
import '../domain/auth_models.dart';

enum LoginStep {
  mobileEntry,
  otpVerification,
}

class LoginState {
  const LoginState({
    this.step = LoginStep.mobileEntry,
    this.mobileDigits = '',
    this.otpDigits = '',
    this.isSubmitting = false,
    this.isResending = false,
    this.mobileError,
    this.otpError,
    this.generalError,
    this.isOfflineError = false,
    this.statusMessage,
    this.otpExpiresAt,
    this.otpSecondsRemaining = 0,
    this.resendSecondsRemaining = 0,
  });

  final LoginStep step;
  final String mobileDigits;
  final String otpDigits;
  final bool isSubmitting;
  final bool isResending;
  final String? mobileError;
  final String? otpError;
  final String? generalError;
  final bool isOfflineError;
  final String? statusMessage;
  final DateTime? otpExpiresAt;
  final int otpSecondsRemaining;
  final int resendSecondsRemaining;

  String get fullMobileNumber => '+91$mobileDigits';

  bool get isOtpExpired =>
      step == LoginStep.otpVerification &&
      otpExpiresAt != null &&
      otpSecondsRemaining <= 0;

  bool get canResend =>
      step == LoginStep.otpVerification &&
      !isResending &&
      !isSubmitting &&
      resendSecondsRemaining <= 0;

  String get formattedOtpExpiry {
    final total = otpSecondsRemaining.clamp(0, 3600);
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  LoginState copyWith({
    LoginStep? step,
    String? mobileDigits,
    String? otpDigits,
    bool? isSubmitting,
    bool? isResending,
    String? mobileError,
    bool clearMobileError = false,
    String? otpError,
    bool clearOtpError = false,
    String? generalError,
    bool clearGeneralError = false,
    bool? isOfflineError,
    String? statusMessage,
    bool clearStatusMessage = false,
    DateTime? otpExpiresAt,
    bool clearOtpExpiresAt = false,
    int? otpSecondsRemaining,
    int? resendSecondsRemaining,
  }) {
    return LoginState(
      step: step ?? this.step,
      mobileDigits: mobileDigits ?? this.mobileDigits,
      otpDigits: otpDigits ?? this.otpDigits,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isResending: isResending ?? this.isResending,
      mobileError:
          clearMobileError ? null : (mobileError ?? this.mobileError),
      otpError: clearOtpError ? null : (otpError ?? this.otpError),
      generalError:
          clearGeneralError ? null : (generalError ?? this.generalError),
      isOfflineError: isOfflineError ?? this.isOfflineError,
      statusMessage:
          clearStatusMessage ? null : (statusMessage ?? this.statusMessage),
      otpExpiresAt:
          clearOtpExpiresAt ? null : (otpExpiresAt ?? this.otpExpiresAt),
      otpSecondsRemaining: otpSecondsRemaining ?? this.otpSecondsRemaining,
      resendSecondsRemaining:
          resendSecondsRemaining ?? this.resendSecondsRemaining,
    );
  }
}

/// Manages the 2-step Mobile OTP login flow.
///
/// Confirmed rules:
/// - Default Indian country code (`+91`) with 10-digit mobile number.
/// - 6-digit numeric OTP.
/// - OTP expires after 5 minutes (server-provided `expiresAt`).
/// - Resend cooldown is 45 seconds.
/// - Unlimited verification attempts; NO lockout.
class LoginController extends AutoDisposeNotifier<LoginState> {
  Timer? _countdownTimer;

  @override
  LoginState build() {
    ref.onDispose(_cancelTimer);
    return const LoginState();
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

    final nowUtc = DateTime.now().toUtc();
    final initialExpirySeconds =
        expiresAt.toUtc().difference(nowUtc).inSeconds.clamp(0, 3600);

    state = state.copyWith(
      otpExpiresAt: expiresAt,
      otpSecondsRemaining: initialExpirySeconds,
      resendSecondsRemaining: resendAfterSeconds.clamp(0, 600),
    );

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final expiry = state.otpExpiresAt;
      if (expiry == null) {
        _cancelTimer();
        return;
      }

      final nextOtpRemaining =
          expiry.toUtc().difference(DateTime.now().toUtc()).inSeconds.clamp(
                0,
                3600,
              );
      final nextResendRemaining =
          (state.resendSecondsRemaining - 1).clamp(0, 600);

      state = state.copyWith(
        otpSecondsRemaining: nextOtpRemaining,
        resendSecondsRemaining: nextResendRemaining,
      );

      if (nextOtpRemaining == 0 && nextResendRemaining == 0) {
        _cancelTimer();
      }
    });
  }

  void updateMobileDigits(String value) {
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
    state = state.copyWith(
      mobileDigits: digitsOnly,
      clearMobileError: true,
      clearGeneralError: true,
      isOfflineError: false,
    );
  }

  void updateOtpDigits(String value) {
    final digitsOnly = value.replaceAll(RegExp(r'\D'), '');
    state = state.copyWith(
      otpDigits: digitsOnly,
      clearOtpError: true,
      clearGeneralError: true,
      isOfflineError: false,
    );
  }

  /// Pre-fills mobile number and kicks off `otp/request` (`purpose: LOGIN`)
  /// right after `POST /registrations/devotees` returns `201` (no token).
  Future<void> startPostRegistrationOtpLogin(String mobileDigits) async {
    final digitsOnly = mobileDigits.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.length != 10 ||
        state.step != LoginStep.mobileEntry ||
        state.isSubmitting ||
        state.isResending) {
      return;
    }
    state = state.copyWith(
      mobileDigits: digitsOnly,
      clearMobileError: true,
      clearGeneralError: true,
      statusMessage:
          'Registration submitted! Verifying your mobile via login OTP to check your approval status.',
    );
    await requestOtp();
  }

  void changeMobileNumber() {
    _cancelTimer();
    state = state.copyWith(
      step: LoginStep.mobileEntry,
      otpDigits: '',
      clearOtpError: true,
      clearGeneralError: true,
      clearStatusMessage: true,
      clearOtpExpiresAt: true,
      isOfflineError: false,
      otpSecondsRemaining: 0,
      resendSecondsRemaining: 0,
    );
  }

  Future<void> requestOtp({bool isResend = false}) async {
    if (state.isSubmitting || state.isResending) return;
    if (isResend && !state.canResend) return;

    final mobile = state.mobileDigits.trim();
    if (mobile.length != 10) {
      state = state.copyWith(
        mobileError: 'Enter your 10-digit mobile number.',
        clearGeneralError: true,
      );
      return;
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile)) {
      state = state.copyWith(
        mobileError: 'Enter a valid Indian mobile number starting with 6–9.',
        clearGeneralError: true,
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: !isResend,
      isResending: isResend,
      clearMobileError: true,
      clearOtpError: true,
      clearGeneralError: true,
      clearStatusMessage: true,
      isOfflineError: false,
    );

    final repo = ref.read(authRepositoryProvider);
    final result = await repo.requestOtp(
      OtpRequestDto(
        mobileNumber: '+91$mobile',
        purpose: OtpPurpose.login,
      ),
    );

    switch (result) {
      case AuthSuccess(:final value):
        state = state.copyWith(
          step: LoginStep.otpVerification,
          isSubmitting: false,
          isResending: false,
          otpDigits: isResend ? '' : state.otpDigits,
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
          final expiry = state.otpExpiresAt ??
              DateTime.now().toUtc().add(const Duration(seconds: 0));
          _startTimer(
            expiresAt: expiry,
            resendAfterSeconds: retryAfter,
          );
        }
        state = state.copyWith(
          isSubmitting: false,
          isResending: false,
          mobileError: failure.fieldErrors['mobileNumber'],
          generalError: failure.fieldErrors.containsKey('mobileNumber')
              ? null
              : failure.message,
          isOfflineError: failure.isOffline,
        );
    }
  }

  Future<void> verifyAndSignIn() async {
    if (state.isSubmitting || state.isResending) return;

    if (state.isOtpExpired) {
      state = state.copyWith(
        otpError: 'This OTP has expired. Tap Resend OTP to get a new code.',
      );
      return;
    }

    final otp = state.otpDigits.trim();
    if (otp.length != 6) {
      state = state.copyWith(
        otpError: 'Enter the 6-digit OTP sent to your mobile number.',
        clearGeneralError: true,
      );
      return;
    }

    state = state.copyWith(
      isSubmitting: true,
      clearOtpError: true,
      clearGeneralError: true,
      clearStatusMessage: true,
      isOfflineError: false,
    );

    final repo = ref.read(authRepositoryProvider);
    final mobileNumber = state.fullMobileNumber;

    // Step 1: Verify OTP -> verificationToken
    final verifyResult = await repo.verifyOtp(
      OtpVerifyRequestDto(
        mobileNumber: mobileNumber,
        otp: otp,
        purpose: OtpPurpose.login,
      ),
    );

    final OtpVerifyResult verified;
    switch (verifyResult) {
      case AuthSuccess(:final value):
        verified = value;
      case AuthError(:final failure):
        // Keep user input intact; unlimited retries allowed (no lockout).
        state = state.copyWith(
          isSubmitting: false,
          otpError: failure.fieldErrors['otp'],
          generalError: failure.fieldErrors.containsKey('otp')
              ? null
              : failure.message,
          isOfflineError: failure.isOffline,
        );
        return;
    }

    // Step 2: Login with verificationToken -> JWT access & refresh tokens
    final loginResult = await repo.login(
      LoginRequestDto(
        mobileNumber: mobileNumber,
        verificationToken: verified.verificationToken,
      ),
    );

    final AuthTokens tokens;
    switch (loginResult) {
      case AuthSuccess(:final value):
        tokens = value;
      case AuthError(:final failure):
        state = state.copyWith(
          isSubmitting: false,
          generalError: failure.message,
          isOfflineError: failure.isOffline,
        );
        return;
    }

    // Step 3: Fetch server-authoritative profile -> hydrate SessionUser
    final profileResult = await repo.fetchCurrentUser(
      accessToken: tokens.accessToken,
      mobileNumber: mobileNumber,
    );

    switch (profileResult) {
      case AuthSuccess(:final value):
        _cancelTimer();
        state = state.copyWith(isSubmitting: false);
        ref.read(sessionControllerProvider.notifier).completeSignIn(
              user: value,
              accessToken: tokens.accessToken,
              refreshToken: tokens.refreshToken,
            );
      case AuthError(:final failure):
        // Backend will return 200 with accountStatus for limited tokens.
        // Keep the 403 fallback routing to /account-status without logging out
        // until the backend fix is deployed everywhere.
        if (failure is ForbiddenFailure) {
          _cancelTimer();
          state = state.copyWith(isSubmitting: false);
          ref.read(sessionControllerProvider.notifier).completeSignIn(
                user: const SessionUser(
                  id: '',
                  uniqueId: '',
                  fullName: '',
                  role: UserRole.devotee,
                  accountStatus: AccountStatus.pendingApproval,
                  residenceStatus: ResidenceStatus.activeResident,
                  centreName: '',
                  groupName: '',
                ),
                accessToken: tokens.accessToken,
                refreshToken: tokens.refreshToken,
              );
          return;
        }
        state = state.copyWith(
          isSubmitting: false,
          generalError: failure.message,
          isOfflineError: failure.isOffline,
        );
    }
  }
}

final loginControllerProvider =
    NotifierProvider.autoDispose<LoginController, LoginState>(
  LoginController.new,
);

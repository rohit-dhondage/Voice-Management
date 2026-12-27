import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/session/session_models.dart';
import '../domain/auth_models.dart';
import 'auth_dtos.dart';
import 'auth_repository.dart';

/// Deterministic mock implementation of [AuthRepository] for frontend
/// development and emulator testing before backend integration.
///
/// Confirmed OTP rules enforced here:
/// - OTP expires after 5 minutes (300 seconds).
/// - Resend cooldown is 45 seconds.
/// - Unlimited verification attempts; NO lockout policy.
/// - OTP is never returned in API responses.
/// - Refresh tokens have no time-based expiry (invalidated only on logout).
///
/// Mock test numbers (`+91` prefix):
/// - `9876543210` -> Active `DEVOTEE`
/// - `9876543211` -> Active `PREACHER`
/// - `9876543212` -> Active `IM`
/// - `9876543213` -> `PENDING_APPROVAL`
/// - `9876543214` -> `REJECTED`
/// - `8888888888` -> Simulates `429` rate-limit error
/// - `9999999999` -> Simulates offline network error
/// - Any other valid 10-digit number -> Active `DEVOTEE`
///
/// Mock OTP: `123456` succeeds; any other 6-digit code returns `401`.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    this.simulatedDelay = const Duration(milliseconds: 500),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const Duration otpExpiryDuration = Duration(minutes: 5);
  static const int resendCooldownSeconds = 45;
  static const String mockValidOtp = '123456';

  final Map<String, DateTime> _activeOtpExpiry = <String, DateTime>{};
  final Set<String> _invalidatedRefreshTokens = <String>{};

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<AuthResult<OtpRequestResult>> requestOtp(OtpRequestDto request) async {
    await _delay();

    if (request.mobileNumber == '+919999999999') {
      return const AuthError<OtpRequestResult>(NetworkFailure());
    }

    if (request.mobileNumber == '+918888888888') {
      return AuthError<OtpRequestResult>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Too Many Requests',
            status: 429,
            detail: 'Please wait a moment before requesting another OTP.',
            instance: '/api/v1/auth/otp/request',
            code: 'RATE_LIMIT_EXCEEDED',
          ),
          retryAfterSeconds: resendCooldownSeconds,
        ),
      );
    }

    if (!RegExp(r'^\+91[6-9]\d{9}$').hasMatch(request.mobileNumber)) {
      return AuthError<OtpRequestResult>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Please enter a valid 10-digit Indian mobile number.',
            instance: '/api/v1/auth/otp/request',
            code: 'VALIDATION_ERROR',
            errors: <FieldError>[
              FieldError(
                field: 'mobileNumber',
                message: 'Enter a valid 10-digit mobile number starting with 6–9.',
              ),
            ],
          ),
        ),
      );
    }

    final expiresAt = _clock().toUtc().add(otpExpiryDuration);
    _activeOtpExpiry[request.mobileNumber] = expiresAt;

    return AuthSuccess<OtpRequestResult>(
      OtpRequestResult(
        expiresAt: expiresAt,
        resendAfterSeconds: resendCooldownSeconds,
      ),
    );
  }

  @override
  Future<AuthResult<OtpVerifyResult>> verifyOtp(
    OtpVerifyRequestDto request,
  ) async {
    await _delay();

    if (request.mobileNumber == '+919999999999') {
      return const AuthError<OtpVerifyResult>(NetworkFailure());
    }

    final expiresAt = _activeOtpExpiry[request.mobileNumber];
    if (expiresAt == null || _clock().toUtc().isAfter(expiresAt)) {
      return AuthError<OtpVerifyResult>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Unauthorized',
            status: 401,
            detail: 'This OTP has expired. Please request a new OTP.',
            instance: '/api/v1/auth/otp/verify',
            code: 'OTP_EXPIRED',
          ),
        ),
      );
    }

    // Unlimited verification attempts allowed; never lock out.
    if (request.otp != mockValidOtp) {
      return AuthError<OtpVerifyResult>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Unauthorized',
            status: 401,
            detail: 'Incorrect OTP. Please try again.',
            instance: '/api/v1/auth/otp/verify',
            code: 'INVALID_OTP',
            errors: <FieldError>[
              FieldError(
                field: 'otp',
                message: 'The 6-digit OTP is incorrect. Please check and retry.',
              ),
            ],
          ),
        ),
      );
    }

    return AuthSuccess<OtpVerifyResult>(
      OtpVerifyResult(
        verificationToken: 'mock-verify-${request.mobileNumber.substring(3)}',
        expiresAt: _clock().toUtc().add(const Duration(minutes: 10)),
      ),
    );
  }

  @override
  Future<AuthResult<AuthTokens>> login(LoginRequestDto request) async {
    await _delay();

    if (!request.verificationToken.startsWith('mock-verify-')) {
      return AuthError<AuthTokens>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Unauthorized',
            status: 401,
            detail: 'Verification token is invalid or expired. Please verify again.',
            instance: '/api/v1/auth/login',
            code: 'INVALID_VERIFICATION_TOKEN',
          ),
        ),
      );
    }

    final suffix = request.mobileNumber.substring(
      request.mobileNumber.length - 4,
    );
    return AuthSuccess<AuthTokens>(
      AuthTokens(
        accessToken: 'mock-access-$suffix-${_clock().millisecondsSinceEpoch}',
        refreshToken: 'mock-refresh-$suffix',
        tokenType: 'Bearer',
        expiresAt: _clock().toUtc().add(const Duration(hours: 1)),
      ),
    );
  }

  @override
  Future<AuthResult<AuthTokens>> refresh(RefreshTokenRequestDto request) async {
    await _delay();

    if (_invalidatedRefreshTokens.contains(request.refreshToken)) {
      return AuthError<AuthTokens>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Unauthorized',
            status: 401,
            detail: 'Your session has been signed out. Please log in again.',
            instance: '/api/v1/auth/refresh',
            code: 'REFRESH_TOKEN_INVALIDATED',
          ),
        ),
      );
    }

    // Rotate refresh token per v0.4.0 contract (old refresh token invalidated).
    _invalidatedRefreshTokens.add(request.refreshToken);
    final rotatedToken =
        'mock-refresh-rotated-${_clock().millisecondsSinceEpoch}';

    return AuthSuccess<AuthTokens>(
      AuthTokens(
        accessToken: 'mock-access-refreshed-${_clock().millisecondsSinceEpoch}',
        refreshToken: rotatedToken,
        tokenType: 'Bearer',
        expiresAt: _clock().toUtc().add(const Duration(hours: 1)),
      ),
    );
  }

  @override
  Future<AuthResult<void>> logout(LogoutRequestDto request) async {
    await _delay();
    _invalidatedRefreshTokens.add(request.refreshToken);
    return const AuthSuccess<void>(null);
  }

  @override
  Future<AuthResult<SessionUser>> fetchCurrentUser({
    required String accessToken,
    required String mobileNumber,
  }) async {
    await _delay();

    final user = switch (mobileNumber) {
      '+919876543211' => const SessionUser(
          id: '00000000-0000-4000-8000-000000000002',
          uniqueId: 'GGD-00003',
          fullName: 'Mock Preacher',
          role: UserRole.preacher,
          accountStatus: AccountStatus.active,
          residenceStatus: ResidenceStatus.activeResident,
          centreName: 'GGD VOICE',
          groupName: 'Yudhishtir',
        ),
      '+919876543212' => const SessionUser(
          id: '00000000-0000-4000-8000-000000000003',
          uniqueId: 'GGD-00007',
          fullName: 'Mock IM',
          role: UserRole.devotee,
          isIm: true,
          accountStatus: AccountStatus.active,
          residenceStatus: ResidenceStatus.activeResident,
          centreName: 'GGD VOICE',
          groupName: 'Bhima',
        ),
      '+919876543213' => const SessionUser(
          id: '00000000-0000-4000-8000-000000000004',
          uniqueId: 'GGD-00099',
          fullName: 'Mock Applicant',
          role: UserRole.devotee,
          accountStatus: AccountStatus.pendingApproval,
          residenceStatus: ResidenceStatus.activeResident,
          centreName: 'GGD VOICE',
          groupName: 'Nakula',
        ),
      '+919876543214' => const SessionUser(
          id: '00000000-0000-4000-8000-000000000005',
          uniqueId: 'GGD-00100',
          fullName: 'Mock Rejected Applicant',
          role: UserRole.devotee,
          accountStatus: AccountStatus.rejected,
          residenceStatus: ResidenceStatus.activeResident,
          centreName: 'GGD VOICE',
          groupName: 'Nakula',
          rejectionReason: 'Please verify your selected counsellor and centre.',
        ),
      _ => const SessionUser(
          id: '00000000-0000-4000-8000-000000000001',
          uniqueId: 'GGD-00012',
          fullName: 'Mock Devotee',
          role: UserRole.devotee,
          accountStatus: AccountStatus.active,
          residenceStatus: ResidenceStatus.activeResident,
          centreName: 'GGD VOICE',
          groupName: 'Arjuna',
        ),
    };

    return AuthSuccess<SessionUser>(user);
  }
}

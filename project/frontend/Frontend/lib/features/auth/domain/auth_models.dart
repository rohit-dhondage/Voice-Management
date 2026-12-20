import '../../../core/network/app_failure.dart';

/// Exact OTP purpose enum from `OtpRequest.purpose` in `openapi.yaml` (v0.2.0).
enum OtpPurpose {
  registration('REGISTRATION'),
  login('LOGIN'),
  mobileChange('MOBILE_CHANGE');

  const OtpPurpose(this.apiValue);

  final String apiValue;
}

/// Result of requesting an OTP (`POST /auth/otp/request`).
class OtpRequestResult {
  const OtpRequestResult({
    required this.expiresAt,
    required this.resendAfterSeconds,
  });

  final DateTime expiresAt;
  final int resendAfterSeconds;
}

/// Result of verifying an OTP (`POST /auth/otp/verify`).
///
/// TODO: `verificationToken` expiry/lifecycle rules are still TBD in `openapi.yaml`.
class OtpVerifyResult {
  const OtpVerifyResult({
    required this.verificationToken,
    required this.expiresAt,
  });

  final String verificationToken;
  final DateTime expiresAt;
}

/// Issued auth tokens (`POST /auth/login` and `POST /auth/refresh`).
///
/// Confirmed rule: refresh tokens have no time-based expiry and stay valid
/// until explicitly invalidated via `POST /auth/logout`.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final DateTime expiresAt;
}

/// Standard auth-flow result returned by repository calls.
sealed class AuthResult<T> {
  const AuthResult();
}

final class AuthSuccess<T> extends AuthResult<T> {
  const AuthSuccess(this.value);

  final T value;
}

final class AuthError<T> extends AuthResult<T> {
  const AuthError(this.failure);

  final AppFailure failure;
}

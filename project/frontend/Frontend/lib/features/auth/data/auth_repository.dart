import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_models.dart';
import '../domain/auth_models.dart';
import 'auth_dtos.dart';
import 'mock_auth_repository.dart';

/// Repository contract matching the Auth module in `openapi.yaml` (v0.2.0).
///
/// Screens and controllers depend solely on this interface so mock calls can
/// later be replaced by a real HTTP client without rewriting UI code.
abstract interface class AuthRepository {
  /// `POST /auth/otp/request`
  Future<AuthResult<OtpRequestResult>> requestOtp(OtpRequestDto request);

  /// `POST /auth/otp/verify`
  Future<AuthResult<OtpVerifyResult>> verifyOtp(OtpVerifyRequestDto request);

  /// `POST /auth/login`
  Future<AuthResult<AuthTokens>> login(LoginRequestDto request);

  /// `POST /auth/refresh`
  Future<AuthResult<AuthTokens>> refresh(RefreshTokenRequestDto request);

  /// `POST /auth/logout`
  Future<AuthResult<void>> logout(LogoutRequestDto request);

  /// Hydrates the authenticated user profile from `GET /users/me`.
  Future<AuthResult<SessionUser>> fetchCurrentUser({
    required String accessToken,
    required String mobileNumber,
  });
}

/// Active [AuthRepository] provider (swappable in tests or production).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return MockAuthRepository();
});

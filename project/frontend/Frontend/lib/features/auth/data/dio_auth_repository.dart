import 'package:dio/dio.dart';

import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/session/session_models.dart';
import '../domain/auth_models.dart';
import 'auth_dtos.dart';
import 'auth_repository.dart';

/// Real Dio implementation of [AuthRepository] matching `openapi.yaml` (v0.4.0).
class DioAuthRepository implements AuthRepository {
  DioAuthRepository(this._dio);

  final Dio _dio;

  @override
  Future<AuthResult<OtpRequestResult>> requestOtp(OtpRequestDto request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/otp/request',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const AuthError<OtpRequestResult>(
          ServerFailure(message: 'Empty response from OTP request endpoint.'),
        );
      }
      final wrapped = ApiResponse<OtpRequestDataDto>.fromJson(
        body,
        (raw) => OtpRequestDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return AuthSuccess<OtpRequestResult>(wrapped.data.toDomain());
    } on DioException catch (err) {
      return AuthError<OtpRequestResult>(AppFailure.fromDioException(err));
    } catch (_) {
      return const AuthError<OtpRequestResult>(UnexpectedFailure());
    }
  }

  @override
  Future<AuthResult<OtpVerifyResult>> verifyOtp(
    OtpVerifyRequestDto request,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/otp/verify',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const AuthError<OtpVerifyResult>(
          ServerFailure(message: 'Empty response from OTP verify endpoint.'),
        );
      }
      final wrapped = ApiResponse<OtpVerifyDataDto>.fromJson(
        body,
        (raw) => OtpVerifyDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return AuthSuccess<OtpVerifyResult>(wrapped.data.toDomain());
    } on DioException catch (err) {
      return AuthError<OtpVerifyResult>(AppFailure.fromDioException(err));
    } catch (_) {
      return const AuthError<OtpVerifyResult>(UnexpectedFailure());
    }
  }

  @override
  Future<AuthResult<AuthTokens>> login(LoginRequestDto request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const AuthError<AuthTokens>(
          ServerFailure(message: 'Empty response from login endpoint.'),
        );
      }
      final wrapped = ApiResponse<AuthDataDto>.fromJson(
        body,
        (raw) => AuthDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return AuthSuccess<AuthTokens>(wrapped.data.toDomain());
    } on DioException catch (err) {
      return AuthError<AuthTokens>(AppFailure.fromDioException(err));
    } catch (_) {
      return const AuthError<AuthTokens>(UnexpectedFailure());
    }
  }

  @override
  Future<AuthResult<AuthTokens>> refresh(RefreshTokenRequestDto request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const AuthError<AuthTokens>(
          ServerFailure(message: 'Empty response from token refresh endpoint.'),
        );
      }
      final wrapped = ApiResponse<AuthDataDto>.fromJson(
        body,
        (raw) => AuthDataDto.fromJson(raw as Map<String, dynamic>),
      );
      return AuthSuccess<AuthTokens>(wrapped.data.toDomain());
    } on DioException catch (err) {
      return AuthError<AuthTokens>(AppFailure.fromDioException(err));
    } catch (_) {
      return const AuthError<AuthTokens>(UnexpectedFailure());
    }
  }

  @override
  Future<AuthResult<void>> logout(LogoutRequestDto request) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        '/auth/logout',
        data: request.toJson(),
      );
      return const AuthSuccess<void>(null);
    } on DioException catch (err) {
      return AuthError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const AuthError<void>(UnexpectedFailure());
    }
  }

  @override
  Future<AuthResult<SessionUser>> fetchCurrentUser({
    required String accessToken,
    required String mobileNumber,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/users/me',
        options: Options(
          headers: <String, dynamic>{
            'Authorization': 'Bearer $accessToken',
          },
        ),
      );
      final body = response.data;
      if (body == null) {
        return const AuthError<SessionUser>(
          ServerFailure(message: 'Empty response from user profile endpoint.'),
        );
      }
      final wrapped = ApiResponse<Map<String, dynamic>>.fromJson(
        body,
        (raw) => raw as Map<String, dynamic>,
      );
      final json = wrapped.data;
      final centre = json['centre'] as Map<String, dynamic>?;
      final group = json['group'] as Map<String, dynamic>?;
      final role = UserRole.fromApi(json['role'] as String? ?? 'DEVOTEE');
      final isIm = role != UserRole.preacher && (json['isIm'] as bool? ?? false);

      return AuthSuccess<SessionUser>(
        SessionUser(
          id: json['id'] as String,
          uniqueId: json['uniqueId'] as String? ?? '',
          fullName: json['fullName'] as String? ?? '',
          role: role,
          isIm: isIm,
          onBreak: json['onBreak'] as bool? ?? false,
          dailySadhanaReminderEnabled:
              json['dailySadhanaReminderEnabled'] as bool? ?? true,
          accountStatus: AccountStatus.fromApi(
            json['accountStatus'] as String? ?? 'PENDING_APPROVAL',
          ),
          residenceStatus: ResidenceStatus.fromApi(
            json['residenceStatus'] as String? ?? 'ACTIVE_RESIDENT',
          ),
          centreName: centre?['name'] as String? ?? '',
          groupName: group?['name'] as String? ?? '',
          rejectionReason: json['rejectionReason'] as String?,
        ),
      );
    } on DioException catch (err) {
      return AuthError<SessionUser>(AppFailure.fromDioException(err));
    } catch (_) {
      return const AuthError<SessionUser>(UnexpectedFailure());
    }
  }
}

import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../profile/domain/profile_models.dart';
import '../domain/registration_models.dart';
import 'registration_dtos.dart';
import 'registration_repository.dart';

/// Allowed image MIME types for `POST /users/me/profile-photo` (v0.4.0).
const Set<String> kAllowedProfilePhotoMimeTypes = <String>{
  'image/jpeg',
  'image/png',
  'image/webp',
};

/// Max size (5 MB) for `POST /users/me/profile-photo` (v0.4.0).
const int kMaxProfilePhotoBytes = 5 * 1024 * 1024;

/// Validates profile photo upload constraints client-side before sending.
AppFailure? validateProfilePhotoUpload({
  required Uint8List bytes,
  required String contentType,
}) {
  if (bytes.isEmpty) {
    return AppFailure.fromProblemDetail(
      const ProblemDetail(
        type: 'about:blank',
        title: 'Validation Failed',
        status: 400,
        detail: 'Selected image file is empty.',
        code: 'INVALID_PHOTO',
      ),
    );
  }
  if (bytes.length > kMaxProfilePhotoBytes) {
    return AppFailure.fromProblemDetail(
      const ProblemDetail(
        type: 'about:blank',
        title: 'Validation Failed',
        status: 400,
        detail: 'Profile photo must be 5 MB or smaller.',
        code: 'PHOTO_TOO_LARGE',
      ),
    );
  }
  if (!kAllowedProfilePhotoMimeTypes.contains(contentType.toLowerCase())) {
    return AppFailure.fromProblemDetail(
      const ProblemDetail(
        type: 'about:blank',
        title: 'Validation Failed',
        status: 400,
        detail: 'Only JPEG, PNG, and WebP images are supported.',
        code: 'UNSUPPORTED_PHOTO_TYPE',
      ),
    );
  }
  return null;
}

/// Real Dio implementation of [RegistrationRepository] matching `openapi.yaml` (v0.4.0).
class DioRegistrationRepository implements RegistrationRepository {
  DioRegistrationRepository(this._dio);

  final Dio _dio;
  RegistrationDraft _draft = const RegistrationDraft();

  @override
  Future<RegistrationResult<RegistrationOptions>> fetchOptions() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/registrations/options');
      final body = response.data;
      if (body == null) {
        return const RegistrationError<RegistrationOptions>(
          ServerFailure(
            message: 'Empty response from registration options endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<RegistrationOptionsDataDto>.fromJson(
        body,
        (raw) => RegistrationOptionsDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return RegistrationSuccess<RegistrationOptions>(wrapped.data.toDomain());
    } on DioException catch (err) {
      return RegistrationError<RegistrationOptions>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const RegistrationError<RegistrationOptions>(UnexpectedFailure());
    }
  }

  @override
  Future<RegistrationResult<RegistrationStatusRecord>> submitDevotee(
    DevoteeRegistrationRequestDto request,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/registrations/devotees',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const RegistrationError<RegistrationStatusRecord>(
          ServerFailure(
            message: 'Empty response from registration endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<RegistrationStatusDataDto>.fromJson(
        body,
        (raw) => RegistrationStatusDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      _draft = RegistrationDraft(
        fullName: request.fullName.trim(),
        email: request.email?.trim() ?? '',
        centreId: request.centreId,
        groupId: request.groupId,
        counsellorId: request.counsellorId,
        residenceStatus: request.residenceStatus,
        profilePhotoUrl: request.profilePhotoUrl,
      );
      return RegistrationSuccess<RegistrationStatusRecord>(
        wrapped.data.toDomain(),
      );
    } on DioException catch (err) {
      return RegistrationError<RegistrationStatusRecord>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const RegistrationError<RegistrationStatusRecord>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<RegistrationResult<RegistrationStatusRecord>> submitPreacherOnboarding(
    PreacherOnboardingRequestDto request,
  ) async {
    if (!FeatureFlags.preacherOnboarding) {
      return RegistrationError<RegistrationStatusRecord>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Feature Disabled',
            status: 501,
            detail: 'Preacher onboarding is disabled by feature flag.',
            code: 'FEATURE_DISABLED',
          ),
        ),
      );
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/registrations/preachers',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const RegistrationError<RegistrationStatusRecord>(
          ServerFailure(
            message: 'Empty response from preacher onboarding endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<RegistrationStatusDataDto>.fromJson(
        body,
        (raw) => RegistrationStatusDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return RegistrationSuccess<RegistrationStatusRecord>(
        wrapped.data.toDomain(),
      );
    } on DioException catch (err) {
      return RegistrationError<RegistrationStatusRecord>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const RegistrationError<RegistrationStatusRecord>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<RegistrationResult<RegistrationStatusRecord>> fetchMyStatus() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/registrations/me/status');
      final body = response.data;
      if (body == null) {
        return const RegistrationError<RegistrationStatusRecord>(
          ServerFailure(
            message: 'Empty response from registration status endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<RegistrationStatusDataDto>.fromJson(
        body,
        (raw) => RegistrationStatusDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return RegistrationSuccess<RegistrationStatusRecord>(
        wrapped.data.toDomain(),
      );
    } on DioException catch (err) {
      return RegistrationError<RegistrationStatusRecord>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const RegistrationError<RegistrationStatusRecord>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<RegistrationResult<RegistrationStatusRecord>> resubmit(
    DevoteeRegistrationResubmitRequestDto request,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/registrations/me/resubmit',
        data: request.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const RegistrationError<RegistrationStatusRecord>(
          ServerFailure(
            message: 'Empty response from registration resubmit endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<RegistrationStatusDataDto>.fromJson(
        body,
        (raw) => RegistrationStatusDataDto.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      _draft = RegistrationDraft(
        fullName: request.fullName.trim(),
        email: request.email?.trim() ?? '',
        centreId: request.centreId,
        groupId: request.groupId,
        counsellorId: request.counsellorId,
        residenceStatus: request.residenceStatus,
        profilePhotoUrl: request.profilePhotoUrl,
      );
      return RegistrationSuccess<RegistrationStatusRecord>(
        wrapped.data.toDomain(),
      );
    } on DioException catch (err) {
      return RegistrationError<RegistrationStatusRecord>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const RegistrationError<RegistrationStatusRecord>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<RegistrationResult<String>> uploadProfilePhoto({
    required Uint8List bytes,
    required String filename,
    required String contentType,
    String? verificationToken,
  }) async {
    final validationError = validateProfilePhotoUpload(
      bytes: bytes,
      contentType: contentType,
    );
    if (validationError != null) {
      return RegistrationError<String>(validationError);
    }

    try {
      final formData = FormData.fromMap(<String, dynamic>{
        'file': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: DioMediaType.parse(contentType),
        ),
      });
      final response = await _dio.post<Map<String, dynamic>>(
        '/users/me/profile-photo',
        data: formData,
        options: Options(
          contentType: Headers.multipartFormDataContentType,
          headers: <String, dynamic>{
            if (verificationToken != null && verificationToken.isNotEmpty)
              'X-Verification-Token': verificationToken,
          },
        ),
      );
      final body = response.data;
      if (body == null) {
        return const RegistrationError<String>(
          ServerFailure(
            message: 'Empty response from profile photo upload endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<Map<String, dynamic>>.fromJson(
        body,
        (raw) => raw as Map<String, dynamic>,
      );
      final url = AppEnv.resolveMediaUrl(
        wrapped.data['profilePhotoUrl'] as String?,
      );
      if (url == null || url.isEmpty) {
        return const RegistrationError<String>(
          ServerFailure(message: 'Photo upload did not return a URL.'),
        );
      }
      return RegistrationSuccess<String>(url);
    } on DioException catch (err) {
      return RegistrationError<String>(AppFailure.fromDioException(err));
    } catch (_) {
      return const RegistrationError<String>(UnexpectedFailure());
    }
  }

  @override
  Future<RegistrationResult<List<AuditHistoryItem>>> fetchRegistrationHistory(
    String registrationId,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/registrations/$registrationId/history',
      );
      final body = response.data;
      if (body == null) {
        return const RegistrationError<List<AuditHistoryItem>>(
          ServerFailure(message: 'Empty response from registration history.'),
        );
      }
      final wrapped = ApiResponse<List<AuditHistoryItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (m) => AuditHistoryItem(
                id: m['id'] as String? ?? '',
                action: m['action'] as String? ?? '',
                actorId: m['actorId'] as String? ?? '',
                actorName: m['actorName'] as String?,
                previousValue: m['previousValue']?.toString(),
                newValue: m['newValue']?.toString(),
                reason: m['reason'] as String?,
                timestamp: AppDateTimeUtils.parseUtcTimestamp(
                  m['timestamp'] as String,
                ),
              ),
            )
            .toList(growable: false),
      );
      return RegistrationSuccess<List<AuditHistoryItem>>(wrapped.data);
    } on DioException catch (err) {
      return RegistrationError<List<AuditHistoryItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const RegistrationError<List<AuditHistoryItem>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  RegistrationDraft getCurrentDraft() => _draft;
}

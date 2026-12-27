import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/session/session_models.dart';
import '../../centres/domain/centre_models.dart';
import '../../counsellor/domain/counsellor_models.dart';
import '../../groups/domain/group_models.dart';
import '../../preacher/data/preacher_dtos.dart';
import '../../preacher/domain/preacher_models.dart';
import '../../registration/data/dio_registration_repository.dart';
import '../domain/user_models.dart';

/// Repository contract matching non-proposed Users endpoints in `openapi.yaml` (v0.4.0).
abstract interface class UserRepository {
  /// `GET /users/me`
  Future<UserResult<ApiUserProfile>> fetchMe();

  /// `PATCH /users/me`
  Future<UserResult<ApiUserProfile>> updateMe({
    String? fullName,
    String? email,
    String? profilePhotoUrl,
  });

  /// `PUT /users/me/notification-settings`
  Future<UserResult<NotificationSettingsPayload>> updateNotificationSettings(
    NotificationSettingsPayload settings,
  );

  /// `POST /users/me/profile-photo` (multipart, max 5 MB JPEG/PNG/WebP)
  Future<UserResult<String>> uploadProfilePhoto({
    required Uint8List bytes,
    required String filename,
    required String contentType,
  });

  /// `PUT /users/me/break` (`FeatureFlags.userOnBreak`)
  Future<UserResult<ApiUserProfile>> toggleOnBreak({required bool onBreak});

  /// `POST /residence-status-requests` (`FeatureFlags.residenceStatusRequests`)
  Future<UserResult<ResidenceStatusChangeItem>> createResidenceStatusRequest({
    required ResidenceStatus requestedStatus,
    String? reason,
  });

  /// `GET /residence-status-requests/me` (`FeatureFlags.residenceStatusRequests`)
  Future<UserResult<List<ResidenceStatusChangeItem>>>
      fetchMyResidenceStatusRequests();

  /// `DELETE /residence-status-requests/{id}` (`FeatureFlags.residenceStatusRequests`)
  Future<UserResult<void>> withdrawResidenceStatusRequest(String requestId);

  /// `DELETE /users/me` (`202 Accepted`, v0.5.0 account deletion request)
  Future<UserResult<void>> requestAccountDeletion();
}

class MockUserRepository implements UserRepository {
  MockUserRepository({
    this.simulatedDelay = Duration.zero,
  });

  final Duration simulatedDelay;

  ApiUserProfile _me = ApiUserProfile(
    id: '00000000-0000-4000-8000-000000000001',
    uniqueId: 'GGD-00012',
    fullName: 'Mock Devotee',
    email: 'devotee@example.com',
    mobileNumber: '+919876543210',
    role: 'DEVOTEE',
    isIm: false,
    onBreak: false,
    dailySadhanaReminderEnabled: true,
    centre: const CentreSummary(id: 'c-ggd', name: 'GGD VOICE'),
    group: const GroupSummary(id: 'grp-arjuna', name: 'Arjuna'),
    counsellor: const CounsellorSummary(
      id: 'preacher-1',
      name: 'HG Madhava Pr',
      centreId: 'c-ggd',
      centreName: 'GGD VOICE',
    ),
    residenceStatus: 'ACTIVE_RESIDENT',
    accountStatus: 'ACTIVE',
    createdAt: DateTime.utc(2026, 6, 1),
  );

  final List<ResidenceStatusChangeItem> _residenceRequests =
      <ResidenceStatusChangeItem>[];

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<UserResult<ApiUserProfile>> fetchMe() async {
    await _delay();
    return UserSuccess<ApiUserProfile>(_me);
  }

  @override
  Future<UserResult<ApiUserProfile>> updateMe({
    String? fullName,
    String? email,
    String? profilePhotoUrl,
  }) async {
    await _delay();
    _me = _me.copyWith(
      fullName: fullName ?? _me.fullName,
      email: email ?? _me.email,
      profilePhotoUrl: profilePhotoUrl ?? _me.profilePhotoUrl,
    );
    return UserSuccess<ApiUserProfile>(_me);
  }

  @override
  Future<UserResult<NotificationSettingsPayload>> updateNotificationSettings(
    NotificationSettingsPayload settings,
  ) async {
    await _delay();
    _me = _me.copyWith(
      dailySadhanaReminderEnabled: settings.dailySadhanaReminderEnabled,
    );
    return UserSuccess<NotificationSettingsPayload>(settings);
  }

  @override
  Future<UserResult<String>> uploadProfilePhoto({
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    await _delay();
    final err = validateProfilePhotoUpload(
      bytes: bytes,
      contentType: contentType,
    );
    if (err != null) return UserError<String>(err);
    final url = 'https://mock.storage.local/profile-photos/$filename';
    _me = _me.copyWith(profilePhotoUrl: url);
    return UserSuccess<String>(url);
  }

  @override
  Future<UserResult<ApiUserProfile>> toggleOnBreak({
    required bool onBreak,
  }) async {
    await _delay();
    _me = _me.copyWith(onBreak: onBreak);
    return UserSuccess<ApiUserProfile>(_me);
  }

  @override
  Future<UserResult<ResidenceStatusChangeItem>> createResidenceStatusRequest({
    required ResidenceStatus requestedStatus,
    String? reason,
  }) async {
    await _delay();
    final item = ResidenceStatusChangeItem(
      id: 'mock-rsr-${_residenceRequests.length + 1}',
      userId: _me.id,
      previousStatus: ResidenceStatus.fromApi(_me.residenceStatus),
      requestedStatus: requestedStatus,
      status: 'PENDING',
      reason: reason?.trim().isEmpty ?? true ? null : reason!.trim(),
      createdAt: DateTime.now().toUtc(),
    );
    _residenceRequests.insert(0, item);
    return UserSuccess<ResidenceStatusChangeItem>(item);
  }

  @override
  Future<UserResult<List<ResidenceStatusChangeItem>>>
      fetchMyResidenceStatusRequests() async {
    await _delay();
    return UserSuccess<List<ResidenceStatusChangeItem>>(
      List<ResidenceStatusChangeItem>.unmodifiable(_residenceRequests),
    );
  }

  @override
  Future<UserResult<void>> withdrawResidenceStatusRequest(
    String requestId,
  ) async {
    await _delay();
    final idx = _residenceRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return UserError<void>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Residence status request not found.',
          ),
        ),
      );
    }
    _residenceRequests.removeAt(idx);
    return const UserSuccess<void>(null);
  }

  @override
  Future<UserResult<void>> requestAccountDeletion() async {
    await _delay();
    return const UserSuccess<void>(null);
  }
}

class DioUserRepository implements UserRepository {
  DioUserRepository(this._dio);

  final Dio _dio;

  @override
  Future<UserResult<ApiUserProfile>> fetchMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/me');
      final body = response.data;
      if (body == null) {
        return const UserError<ApiUserProfile>(
          ServerFailure(message: 'Empty response from user profile endpoint.'),
        );
      }
      final parsed = ApiResponse<ApiUserProfile>.fromJson(
        body,
        (raw) => ApiUserProfile.fromJson(raw as Map<String, dynamic>),
      );
      final resolved = parsed.data.copyWith(
        profilePhotoUrl: AppEnv.resolveMediaUrl(parsed.data.profilePhotoUrl),
      );
      return UserSuccess<ApiUserProfile>(resolved);
    } on DioException catch (err) {
      return UserError<ApiUserProfile>(AppFailure.fromDioException(err));
    } catch (_) {
      return const UserError<ApiUserProfile>(UnexpectedFailure());
    }
  }

  @override
  Future<UserResult<ApiUserProfile>> updateMe({
    String? fullName,
    String? email,
    String? profilePhotoUrl,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/users/me',
        data: <String, dynamic>{
          if (fullName != null) 'fullName': fullName,
          if (email != null) 'email': email,
          if (profilePhotoUrl != null) 'profilePhotoUrl': profilePhotoUrl,
        },
      );
      final body = response.data;
      if (body == null) {
        return const UserError<ApiUserProfile>(
          ServerFailure(message: 'Empty response from update profile endpoint.'),
        );
      }
      final parsed = ApiResponse<ApiUserProfile>.fromJson(
        body,
        (raw) => ApiUserProfile.fromJson(raw as Map<String, dynamic>),
      );
      final resolved = parsed.data.copyWith(
        profilePhotoUrl: AppEnv.resolveMediaUrl(parsed.data.profilePhotoUrl),
      );
      return UserSuccess<ApiUserProfile>(resolved);
    } on DioException catch (err) {
      return UserError<ApiUserProfile>(AppFailure.fromDioException(err));
    } catch (_) {
      return const UserError<ApiUserProfile>(UnexpectedFailure());
    }
  }

  @override
  Future<UserResult<NotificationSettingsPayload>> updateNotificationSettings(
    NotificationSettingsPayload settings,
  ) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/users/me/notification-settings',
        data: settings.toJson(),
      );
      final body = response.data;
      if (body == null) {
        return const UserError<NotificationSettingsPayload>(
          ServerFailure(
            message: 'Empty response from notification settings endpoint.',
          ),
        );
      }
      final wrapped = ApiResponse<NotificationSettingsPayload>.fromJson(
        body,
        (raw) => NotificationSettingsPayload.fromJson(
          raw as Map<String, dynamic>,
        ),
      );
      return UserSuccess<NotificationSettingsPayload>(wrapped.data);
    } on DioException catch (err) {
      return UserError<NotificationSettingsPayload>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const UserError<NotificationSettingsPayload>(UnexpectedFailure());
    }
  }

  @override
  Future<UserResult<String>> uploadProfilePhoto({
    required Uint8List bytes,
    required String filename,
    required String contentType,
  }) async {
    final validationError = validateProfilePhotoUpload(
      bytes: bytes,
      contentType: contentType,
    );
    if (validationError != null) {
      return UserError<String>(validationError);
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
        options: Options(contentType: Headers.multipartFormDataContentType),
      );
      final body = response.data;
      if (body == null) {
        return const UserError<String>(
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
        return const UserError<String>(
          ServerFailure(message: 'Photo upload did not return a URL.'),
        );
      }
      return UserSuccess<String>(url);
    } on DioException catch (err) {
      return UserError<String>(AppFailure.fromDioException(err));
    } catch (_) {
      return const UserError<String>(UnexpectedFailure());
    }
  }

  UserError<T> _featureDisabled<T>(String feature) => UserError<T>(
        AppFailure.fromProblemDetail(
          ProblemDetail(
            type: 'about:blank',
            title: 'Feature Disabled',
            status: 501,
            detail: '$feature is disabled by feature flag.',
            code: 'FEATURE_DISABLED',
          ),
        ),
      );

  @override
  Future<UserResult<ApiUserProfile>> toggleOnBreak({
    required bool onBreak,
  }) async {
    if (!FeatureFlags.userOnBreak) {
      return _featureDisabled<ApiUserProfile>('On Break toggle');
    }
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/users/me/break',
        data: <String, dynamic>{'onBreak': onBreak},
      );
      final body = response.data;
      if (body == null) {
        return const UserError<ApiUserProfile>(
          ServerFailure(message: 'Empty response from On Break toggle.'),
        );
      }
      final parsed = ApiResponse<ApiUserProfile>.fromJson(
        body,
        (raw) => ApiUserProfile.fromJson(raw as Map<String, dynamic>),
      );
      final resolved = parsed.data.copyWith(
        profilePhotoUrl: AppEnv.resolveMediaUrl(parsed.data.profilePhotoUrl),
      );
      return UserSuccess<ApiUserProfile>(resolved);
    } on DioException catch (err) {
      return UserError<ApiUserProfile>(AppFailure.fromDioException(err));
    } catch (_) {
      return const UserError<ApiUserProfile>(UnexpectedFailure());
    }
  }

  @override
  Future<UserResult<ResidenceStatusChangeItem>> createResidenceStatusRequest({
    required ResidenceStatus requestedStatus,
    String? reason,
  }) async {
    if (!FeatureFlags.residenceStatusRequests) {
      return _featureDisabled<ResidenceStatusChangeItem>(
        'Residence status requests',
      );
    }
    try {
      final trimmed = reason?.trim();
      final response = await _dio.post<Map<String, dynamic>>(
        '/residence-status-requests',
        data: <String, dynamic>{
          'requestedStatus': requestedStatus.apiValue,
          if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
        },
      );
      final body = response.data;
      if (body == null) {
        return const UserError<ResidenceStatusChangeItem>(
          ServerFailure(
            message: 'Empty response from residence status request.',
          ),
        );
      }
      final wrapped = ApiResponse<ResidenceStatusChangeItem>.fromJson(
        body,
        (raw) =>
            ResidenceStatusChangeItemDto.fromJson(raw as Map<String, dynamic>),
      );
      return UserSuccess<ResidenceStatusChangeItem>(wrapped.data);
    } on DioException catch (err) {
      return UserError<ResidenceStatusChangeItem>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const UserError<ResidenceStatusChangeItem>(UnexpectedFailure());
    }
  }

  @override
  Future<UserResult<List<ResidenceStatusChangeItem>>>
      fetchMyResidenceStatusRequests() async {
    if (!FeatureFlags.residenceStatusRequests) {
      return _featureDisabled<List<ResidenceStatusChangeItem>>(
        'Residence status requests',
      );
    }
    try {
      final response =
          await _dio.get<Map<String, dynamic>>('/residence-status-requests/me');
      final body = response.data;
      if (body == null) {
        return const UserError<List<ResidenceStatusChangeItem>>(
          ServerFailure(
            message: 'Empty response from residence status list.',
          ),
        );
      }
      final wrapped = ApiResponse<List<ResidenceStatusChangeItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(ResidenceStatusChangeItemDto.fromJson)
            .toList(growable: false),
      );
      return UserSuccess<List<ResidenceStatusChangeItem>>(wrapped.data);
    } on DioException catch (err) {
      return UserError<List<ResidenceStatusChangeItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const UserError<List<ResidenceStatusChangeItem>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<UserResult<void>> withdrawResidenceStatusRequest(
    String requestId,
  ) async {
    if (!FeatureFlags.residenceStatusRequests) {
      return _featureDisabled<void>('Residence status requests');
    }
    try {
      await _dio.delete<void>('/residence-status-requests/$requestId');
      return const UserSuccess<void>(null);
    } on DioException catch (err) {
      return UserError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const UserError<void>(UnexpectedFailure());
    }
  }

  @override
  Future<UserResult<void>> requestAccountDeletion() async {
    try {
      await _dio.delete<Map<String, dynamic>>('/users/me');
      return const UserSuccess<void>(null);
    } on DioException catch (err) {
      return UserError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const UserError<void>(UnexpectedFailure());
    }
  }
}

final userRepositoryProvider = Provider<UserRepository>((ref) {
  if (AppEnv.useMock) {
    return MockUserRepository();
  }
  return DioUserRepository(ref.watch(dioProvider));
});

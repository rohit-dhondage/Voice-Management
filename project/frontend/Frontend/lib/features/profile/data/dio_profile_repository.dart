import 'package:dio/dio.dart';

import '../../../core/config/app_env.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/session/session_models.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../auth/domain/auth_models.dart';
import '../domain/profile_models.dart';
import 'profile_dtos.dart';
import 'profile_repository.dart';

/// Real Dio implementation of [ProfileRepository] matching `openapi.yaml` (v0.4.0).
/// Proposed centre-transfer endpoints remain strictly gated behind [FeatureFlags.centreTransfer].
class DioProfileRepository implements ProfileRepository {
  DioProfileRepository(this._dio);

  final Dio _dio;

  UserProfile _mapUser(Map<String, dynamic> json) {
    final centre = json['centre'] as Map<String, dynamic>?;
    final group = json['group'] as Map<String, dynamic>?;
    final counsellor = json['counsellor'] as Map<String, dynamic>?;
    final role = UserRole.fromApi(json['role'] as String? ?? 'DEVOTEE');
    return UserProfile(
      id: json['id'] as String,
      uniqueId: json['uniqueId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String?,
      mobileNumber: json['mobileNumber'] as String? ?? '',
      role: role,
      isIm: role != UserRole.preacher && (json['isIm'] as bool? ?? false),
      isCentreHead:
          role == UserRole.preacher && (json['isCentreHead'] as bool? ?? false),
      onBreak: json['onBreak'] as bool? ?? false,
      dailySadhanaReminderEnabled:
          json['dailySadhanaReminderEnabled'] as bool? ?? true,
      centre: centre != null
          ? ProfileCentreSummary(
              id: centre['id'] as String,
              name: centre['name'] as String,
            )
          : null,
      group: group != null
          ? ProfileGroupSummary(
              id: group['id'] as String,
              name: group['name'] as String,
            )
          : null,
      counsellor: counsellor != null
          ? ProfileCounsellorSummary(
              id: counsellor['id'] as String,
              name: counsellor['name'] as String,
              centreId: counsellor['centreId'] as String?,
              centreName: counsellor['centreName'] as String?,
            )
          : null,
      residenceStatus: ResidenceStatus.fromApi(
        json['residenceStatus'] as String? ?? 'ACTIVE_RESIDENT',
      ),
      accountStatus: AccountStatus.fromApi(
        json['accountStatus'] as String? ?? 'ACTIVE',
      ),
      rejectionReason: json['rejectionReason'] as String?,
      profilePhotoUrl: AppEnv.resolveMediaUrl(
        json['profilePhotoUrl'] as String?,
      ),
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
    );
  }

  AuditHistoryItem _mapAudit(Map<String, dynamic> json) {
    return AuditHistoryItem(
      id: json['id'] as String,
      action: json['action'] as String,
      actorId: json['actorId'] as String,
      actorName: json['actorName'] as String?,
      actorType: json['actorType'] as String?,
      previousValue: json['previousValue'] as String?,
      newValue: json['newValue'] as String?,
      reason: json['reason'] as String?,
      timestamp: AppDateTimeUtils.parseUtcTimestamp(
        json['timestamp'] as String,
      ),
    );
  }

  CounsellorChangeRequest _mapCounsellorReq(Map<String, dynamic> json) {
    final statusStr = json['status'] as String? ?? 'PENDING';
    final status = CounsellorChangeStatus.values.firstWhere(
      (s) => s.apiValue == statusStr,
      orElse: () => CounsellorChangeStatus.pending,
    );
    final rawUpdated = json['updatedAt'] as String?;
    return CounsellorChangeRequest(
      id: json['id'] as String,
      devoteeId: json['devoteeId'] as String,
      currentCounsellorId: json['currentCounsellorId'] as String,
      requestedCounsellorId: json['requestedCounsellorId'] as String,
      requestedCounsellorName: json['requestedCounsellorName'] as String?,
      status: status,
      reason: json['reason'] as String?,
      decisionReason: json['decisionReason'] as String?,
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
      updatedAt: rawUpdated != null
          ? AppDateTimeUtils.parseUtcTimestamp(rawUpdated)
          : null,
    );
  }

  @override
  Future<ProfileResult<UserProfile>> fetchMyProfile() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/users/me');
      final body = res.data;
      if (body == null) {
        return const ProfileError<UserProfile>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<UserProfile>.fromJson(
        body,
        (raw) => _mapUser(raw as Map<String, dynamic>),
      );
      return ProfileSuccess<UserProfile>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<UserProfile>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ProfileError<UserProfile>(UnexpectedFailure());
    }
  }

  @override
  Future<ProfileResult<UserProfile>> updateMyProfile(
    UpdateUserProfileRequestDto request,
  ) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        '/users/me',
        data: request.toJson(),
      );
      final body = res.data;
      if (body == null) {
        return const ProfileError<UserProfile>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<UserProfile>.fromJson(
        body,
        (raw) => _mapUser(raw as Map<String, dynamic>),
      );
      return ProfileSuccess<UserProfile>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<UserProfile>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ProfileError<UserProfile>(UnexpectedFailure());
    }
  }

  @override
  Future<ProfileResult<List<AuditHistoryItem>>> fetchMyHistory() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/users/me/history');
      final body = res.data;
      if (body == null) {
        return const ProfileError<List<AuditHistoryItem>>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<List<AuditHistoryItem>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(_mapAudit)
            .toList(growable: false),
      );
      return ProfileSuccess<List<AuditHistoryItem>>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<List<AuditHistoryItem>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const ProfileError<List<AuditHistoryItem>>(UnexpectedFailure());
    }
  }

  @override
  Future<ProfileResult<OtpRequestResult>> requestMobileChange(
    MobileChangeRequestDto request,
  ) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/users/me/mobile-change/request',
        data: request.toJson(),
      );
      final body = res.data;
      if (body == null) {
        return const ProfileError<OtpRequestResult>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<OtpRequestResult>.fromJson(
        body,
        (raw) {
          final map = raw as Map<String, dynamic>;
          return OtpRequestResult(
            expiresAt: AppDateTimeUtils.parseUtcTimestamp(
              map['expiresAt'] as String,
            ),
            resendAfterSeconds: map['resendAfterSeconds'] as int? ?? 45,
          );
        },
      );
      return ProfileSuccess<OtpRequestResult>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<OtpRequestResult>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ProfileError<OtpRequestResult>(UnexpectedFailure());
    }
  }

  @override
  Future<ProfileResult<UserProfile>> verifyMobileChange(
    MobileChangeVerifyRequestDto request,
  ) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/users/me/mobile-change/verify',
        data: request.toJson(),
      );
      final body = res.data;
      if (body == null) {
        return const ProfileError<UserProfile>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<UserProfile>.fromJson(
        body,
        (raw) => _mapUser(raw as Map<String, dynamic>),
      );
      return ProfileSuccess<UserProfile>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<UserProfile>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ProfileError<UserProfile>(UnexpectedFailure());
    }
  }

  @override
  Future<ProfileResult<bool>> updateNotificationSettings({
    required bool dailySadhanaReminderEnabled,
  }) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        '/users/me/notification-settings',
        data: <String, dynamic>{
          'dailySadhanaReminderEnabled': dailySadhanaReminderEnabled,
        },
      );
      final body = res.data;
      if (body == null) {
        return const ProfileError<bool>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<bool>.fromJson(
        body,
        (raw) => (raw as Map<String, dynamic>)['dailySadhanaReminderEnabled']
                as bool? ??
            dailySadhanaReminderEnabled,
      );
      return ProfileSuccess<bool>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<bool>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ProfileError<bool>(UnexpectedFailure());
    }
  }

  @override
  Future<ProfileResult<List<ProfileCounsellorSummary>>>
      fetchAvailableCounsellors({String? centreId}) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/preachers/available',
        queryParameters: <String, dynamic>{
          if (centreId != null && centreId.isNotEmpty) 'centreId': centreId,
        },
      );
      final body = res.data;
      if (body == null) {
        return const ProfileError<List<ProfileCounsellorSummary>>(
          ServerFailure(message: 'Empty response from server.'),
        );
      }
      final wrapped = ApiResponse<List<ProfileCounsellorSummary>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (m) => ProfileCounsellorSummary(
                id: m['id'] as String,
                name: m['name'] as String,
                centreId: m['centreId'] as String?,
                centreName: m['centreName'] as String?,
              ),
            )
            .toList(growable: false),
      );
      return ProfileSuccess<List<ProfileCounsellorSummary>>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<List<ProfileCounsellorSummary>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const ProfileError<List<ProfileCounsellorSummary>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<ProfileResult<CounsellorChangeRequest>> createCounsellorChangeRequest(
    CounsellorChangeRequestCreateDto request,
  ) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/counsellor-change-requests',
        data: request.toJson(),
      );
      final body = res.data;
      if (body == null) {
        return const ProfileError<CounsellorChangeRequest>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<CounsellorChangeRequest>.fromJson(
        body,
        (raw) => _mapCounsellorReq(raw as Map<String, dynamic>),
      );
      return ProfileSuccess<CounsellorChangeRequest>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<CounsellorChangeRequest>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const ProfileError<CounsellorChangeRequest>(UnexpectedFailure());
    }
  }

  @override
  Future<ProfileResult<List<CounsellorChangeRequest>>>
      fetchMyCounsellorChangeRequests() async {
    try {
      final res =
          await _dio.get<Map<String, dynamic>>('/counsellor-change-requests/me');
      final body = res.data;
      if (body == null) {
        return const ProfileError<List<CounsellorChangeRequest>>(
          ServerFailure(message: 'Empty response from server.'),
        );
      }
      final wrapped = ApiResponse<List<CounsellorChangeRequest>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(_mapCounsellorReq)
            .toList(growable: false),
      );
      return ProfileSuccess<List<CounsellorChangeRequest>>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<List<CounsellorChangeRequest>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const ProfileError<List<CounsellorChangeRequest>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<ProfileResult<List<ProfileCentreSummary>>> fetchCentres() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/centres');
      final body = res.data;
      if (body == null) {
        return const ProfileError<List<ProfileCentreSummary>>(ServerFailure(message: 'Empty response from server.'));
      }
      final wrapped = ApiResponse<List<ProfileCentreSummary>>.fromJson(
        body,
        (raw) => (raw as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .map(
              (m) => ProfileCentreSummary(
                id: m['id'] as String,
                name: m['name'] as String,
              ),
            )
            .toList(growable: false),
      );
      return ProfileSuccess<List<ProfileCentreSummary>>(wrapped.data);
    } on DioException catch (err) {
      return ProfileError<List<ProfileCentreSummary>>(
        AppFailure.fromDioException(err),
      );
    } catch (_) {
      return const ProfileError<List<ProfileCentreSummary>>(
        UnexpectedFailure(),
      );
    }
  }

  @override
  Future<ProfileResult<CentreTransferRequest>> createCentreTransferRequest(
    CentreTransferRequestCreateDto request,
  ) async {
    if (!FeatureFlags.centreTransfer) {
      return const ProfileError<CentreTransferRequest>(
        ForbiddenFailure(message: 'Centre transfer is not enabled yet.'),
      );
    }
    return const ProfileError<CentreTransferRequest>(
      ForbiddenFailure(message: 'Centre transfer module is pending approval.'),
    );
  }

  @override
  Future<ProfileResult<List<CentreTransferRequest>>>
      fetchMyCentreTransferRequests() async {
    if (!FeatureFlags.centreTransfer) {
      return const ProfileSuccess<List<CentreTransferRequest>>(
        <CentreTransferRequest>[],
      );
    }
    return const ProfileSuccess<List<CentreTransferRequest>>(
      <CentreTransferRequest>[],
    );
  }

  @override
  Future<ProfileResult<List<AuditHistoryItem>>> fetchMyCentreHistory() async {
    if (!FeatureFlags.centreTransfer) {
      return const ProfileSuccess<List<AuditHistoryItem>>(
        <AuditHistoryItem>[],
      );
    }
    return const ProfileSuccess<List<AuditHistoryItem>>(<AuditHistoryItem>[]);
  }

  @override
  Future<ProfileResult<void>> requestAccountDeletion() async {
    try {
      await _dio.delete<Map<String, dynamic>>('/users/me');
      return const ProfileSuccess<void>(null);
    } on DioException catch (err) {
      return ProfileError<void>(AppFailure.fromDioException(err));
    } catch (_) {
      return const ProfileError<void>(UnexpectedFailure());
    }
  }
}

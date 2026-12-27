import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/dio_client.dart';
import '../../auth/domain/auth_models.dart';
import '../domain/profile_models.dart';
import 'dio_profile_repository.dart';
import 'mock_profile_repository.dart';
import 'profile_dtos.dart';

/// Repository contract matching `openapi.yaml` (v0.2.0) strictly.
///
/// NOTE: Residence status change endpoints are intentionally NOT included
/// because they are not yet present in `openapi.yaml` (v0.2.0).
abstract interface class ProfileRepository {
  /// `GET /users/me`
  Future<ProfileResult<UserProfile>> fetchMyProfile();

  /// `PATCH /users/me`
  Future<ProfileResult<UserProfile>> updateMyProfile(
    UpdateUserProfileRequestDto request,
  );

  /// `GET /users/me/history`
  Future<ProfileResult<List<AuditHistoryItem>>> fetchMyHistory();

  /// `POST /users/me/mobile-change/request`
  Future<ProfileResult<OtpRequestResult>> requestMobileChange(
    MobileChangeRequestDto request,
  );

  /// `POST /users/me/mobile-change/verify`
  Future<ProfileResult<UserProfile>> verifyMobileChange(
    MobileChangeVerifyRequestDto request,
  );

  /// `PUT /users/me/notification-settings`
  Future<ProfileResult<bool>> updateNotificationSettings({
    required bool dailySadhanaReminderEnabled,
  });

  /// `GET /preachers/available`
  Future<ProfileResult<List<ProfileCounsellorSummary>>>
      fetchAvailableCounsellors({String? centreId});

  /// `POST /counsellor-change-requests`
  Future<ProfileResult<CounsellorChangeRequest>> createCounsellorChangeRequest(
    CounsellorChangeRequestCreateDto request,
  );

  /// `GET /counsellor-change-requests/me`
  Future<ProfileResult<List<CounsellorChangeRequest>>>
      fetchMyCounsellorChangeRequests();

  /// `GET /centres`
  Future<ProfileResult<List<ProfileCentreSummary>>> fetchCentres();

  /// `POST /centre-transfer-requests` (`x-proposed: true`)
  Future<ProfileResult<CentreTransferRequest>> createCentreTransferRequest(
    CentreTransferRequestCreateDto request,
  );

  /// `GET /centre-transfer-requests/me` (`x-proposed: true`)
  Future<ProfileResult<List<CentreTransferRequest>>>
      fetchMyCentreTransferRequests();

  /// `GET /users/me/centre-history` (`x-proposed: true`)
  Future<ProfileResult<List<AuditHistoryItem>>> fetchMyCentreHistory();

  /// `DELETE /users/me` (`202 Accepted`, v0.5.0 account deletion request)
  Future<ProfileResult<void>> requestAccountDeletion();
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (AppEnv.useMock) {
    return MockProfileRepository();
  }
  return DioProfileRepository(ref.watch(dioProvider));
});

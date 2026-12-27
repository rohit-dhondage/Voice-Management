import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/dio_client.dart';
import '../../../shared/models/decision_request.dart';
import '../../sadhana/domain/sadhana_models.dart';
import '../../seva/domain/seva_models.dart';
import '../../users/domain/user_models.dart';
import '../domain/preacher_models.dart';
import 'dio_preacher_repository.dart';
import 'mock_preacher_repository.dart';
import 'preacher_dtos.dart';

/// Repository contract matching the Preacher module in `openapi.yaml` (v0.4.0).
///
/// Preachers are strictly view-only for Sadhana entries/scores, Seva
/// completions, and IM Seva allocations. A preacher can never be an IM.
///
/// Optional/proposed endpoints (`onboarding`, `devotee drill-down`,
/// `group promotion`, `residence-status queues`) stay gated behind
/// `FeatureFlags`.
abstract interface class PreacherRepository {
  /// `GET /preacher/dashboard`
  Future<PreacherResult<PreacherDashboardData>> fetchDashboard();

  /// `GET /preacher/counselees`
  Future<PreacherResult<List<DevoteeSummary>>> fetchCounselees({
    String? groupId,
    String? search,
    int page = 0,
    int size = 50,
  });

  /// `GET /preacher/centre-residents`
  Future<PreacherResult<List<DevoteeSummary>>> fetchCentreResidents({
    String? groupId,
    String? search,
    int page = 0,
    int size = 50,
  });

  /// `GET /preacher/devotees` (deduplicated with `relationship`)
  Future<PreacherResult<List<MonitoredDevoteeItem>>> fetchMonitoredDevotees({
    String? groupId,
    DevoteeRelationship? relationship,
    String? search,
    int page = 0,
    int size = 50,
  });

  /// `POST /preacher/devotees/{id}/suspend` (reason mandatory)
  Future<PreacherResult<ApiUserProfile>> suspendDevotee(
    String devoteeId,
    SuspendDevoteeRequestDto request,
  );

  /// `POST /preacher/devotees/{id}/reactivate`
  Future<PreacherResult<ApiUserProfile>> reactivateDevotee(String devoteeId);

  /// `PUT /preacher/devotees/{id}/residence-status`
  /// Setting `NON_RESIDENT` releases future booked Sevas.
  Future<PreacherResult<ApiUserProfile>> updateResidenceStatus(
    String devoteeId,
    DirectResidenceStatusRequestDto request,
  );

  /// `GET /preacher/registrations/pending`
  Future<PreacherResult<List<PreacherRegistrationItem>>>
      fetchPendingRegistrations({
    int page = 0,
    int size = 50,
  });

  /// `POST /preacher/registrations/{id}/decision`
  Future<PreacherResult<void>> decideRegistration(
    String registrationId,
    DecisionRequestDto decision,
  );

  /// `GET /preacher/requests/pending`
  Future<PreacherResult<List<PreacherRequestItem>>> fetchPendingRequests({
    int page = 0,
    int size = 50,
  });

  /// `POST /preacher/requests/{id}/decision`
  Future<PreacherResult<PreacherRequestItem>> decideRequest(
    String requestId,
    DecisionRequestDto decision,
  );

  // ── Proposed / flag-gated endpoints ────────────────────────────────────────

  /// `GET /preacher/onboarding/pending` (`FeatureFlags.preacherOnboarding`)
  Future<PreacherResult<List<PreacherRegistrationItem>>>
      fetchPendingOnboarding({
    int page = 0,
    int size = 50,
  });

  /// `POST /preacher/onboarding/{id}/decision` (`FeatureFlags.preacherOnboarding`)
  Future<PreacherResult<void>> decideOnboarding(
    String onboardingId,
    DecisionRequestDto decision,
  );

  /// `GET /preacher/devotees/{devoteeId}/sadhana` (read-only,
  /// `FeatureFlags.preacherDevoteeDrillDown`)
  Future<PreacherResult<List<SadhanaWeek>>> fetchDevoteeSadhanaHistory(
    String devoteeId, {
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 20,
  });

  /// `GET /preacher/devotees/{devoteeId}/seva` (read-only,
  /// `FeatureFlags.preacherDevoteeDrillDown`)
  Future<PreacherResult<List<SevaAssignmentData>>> fetchDevoteeSevaHistory(
    String devoteeId, {
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 20,
  });

  /// `POST /preacher/counselees/{id}/promote`
  /// (`FeatureFlags.preacherGroupPromotion`)
  Future<PreacherResult<ApiUserProfile>> promoteCounselee(
    String devoteeId,
    GroupPromotionRequestDto request,
  );

  /// `GET /preacher/residence-status-requests/pending`
  /// (`FeatureFlags.preacherResidenceStatusQueue`)
  Future<PreacherResult<List<ResidenceStatusChangeItem>>>
      fetchPendingResidenceStatusRequests({
    int page = 0,
    int size = 50,
  });

  /// `POST /preacher/residence-status-requests/{id}/decision`
  /// (`FeatureFlags.preacherResidenceStatusQueue`)
  Future<PreacherResult<ResidenceStatusChangeItem>>
      decideResidenceStatusRequest(
    String requestId,
    DecisionRequestDto decision,
  );
}

final preacherRepositoryProvider = Provider<PreacherRepository>((ref) {
  if (AppEnv.useMock) {
    return MockPreacherRepository();
  }
  return DioPreacherRepository(ref.watch(dioProvider));
});

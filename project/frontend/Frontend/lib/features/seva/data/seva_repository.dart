import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/server_clock.dart';
import '../../../shared/models/decision_request.dart';
import '../../profile/domain/profile_models.dart';
import '../domain/seva_models.dart';
import 'dio_seva_repository.dart';
import 'mock_seva_repository.dart';
import 'seva_dtos.dart';

/// Repository contract matching the Seva v2 module in `openapi.yaml` (v0.4.0).
///
/// Non-proposed core endpoints are always available. Endpoints marked
/// `x-proposed: true` stay gated behind `FeatureFlags` (`false` by default).
abstract interface class SevaRepository {
  // ── Non-proposed core endpoints ────────────────────────────────────────────

  /// `GET /seva/catalogue`
  Future<SevaResult<List<SevaCatalogueItem>>> fetchCatalogue({
    int page = 0,
    int size = 50,
  });

  /// `GET /seva/roster/weekly?weekStartDate=`
  Future<SevaResult<WeeklySevaRosterData>> fetchWeeklyRoster(
    DateTime weekStartDate,
  );

  /// `GET /seva/assignments/me?page=&size=`
  Future<SevaResult<List<SevaAssignmentData>>> fetchMyAssignments({
    int page = 0,
    int size = 50,
  });

  /// `GET /seva/assignments/{id}`
  Future<SevaResult<SevaAssignmentData>> fetchAssignmentById(
    String assignmentId,
  );

  /// `POST /seva/assignments/{id}/completion`
  Future<SevaResult<SevaCompletion>> reportCompletion(
    String assignmentId,
    SevaCompletionReportRequestDto request,
  );

  /// `GET /seva/completions/me?page=&size=`
  Future<SevaResult<List<SevaCompletion>>> fetchMyCompletions({
    int page = 0,
    int size = 50,
  });

  // ── Proposed endpoints (gated behind FeatureFlags) ─────────────────────────

  /// `GET /seva/weeks/{weekStartDate}/status` (`FeatureFlags.sevaWeekStatus`)
  Future<SevaResult<SevaWeekStatusData?>> fetchWeekStatus(
    DateTime weekStartDate,
  );

  /// `GET /seva/availability?date=` (`FeatureFlags.sevaAvailability`)
  Future<SevaResult<List<SevaAvailabilityItem>>> fetchAvailability(
    DateTime date,
  );

  /// `POST /seva/bookings` (`FeatureFlags.sevaDirectBooking`)
  Future<SevaResult<SevaAssignmentData>> bookSeva(
    SevaBookingCreateRequestDto request,
  );

  /// `GET /seva/me/weekly-progress?weekStartDate=` (`FeatureFlags.sevaWeeklyProgress`)
  Future<SevaResult<SevaWeeklyProgressData?>> fetchWeeklyProgress(
    DateTime weekStartDate,
  );

  /// `GET /seva/assignments/{id}/replacement-candidates` (`FeatureFlags.sevaPeerReplacement`)
  Future<SevaResult<List<SevaReplacementCandidate>>> fetchReplacementCandidates(
    String assignmentId,
  );

  /// `POST /seva/assignments/{id}/replacement-requests` (`FeatureFlags.sevaPeerReplacement`)
  Future<SevaResult<List<SevaReplacementRequestData>>> sendReplacementRequests(
    String assignmentId,
    SevaReplacementRequestCreateDto request,
  );

  /// `GET /seva/replacement-requests/incoming` (`FeatureFlags.sevaPeerReplacement`)
  Future<SevaResult<List<SevaReplacementRequestData>>>
      fetchIncomingReplacements({
    int page = 0,
    int size = 50,
  });

  /// `GET /seva/replacement-requests/outgoing` (`FeatureFlags.sevaPeerReplacement`)
  Future<SevaResult<List<SevaReplacementRequestData>>>
      fetchOutgoingReplacements({
    int page = 0,
    int size = 50,
  });

  /// `POST /seva/replacement-requests/{id}/decision` (`FeatureFlags.sevaPeerReplacement`)
  Future<SevaResult<SevaReplacementRequestData>> decideReplacement(
    String requestId,
    DecisionRequestDto decision,
  );

  /// `POST /seva/replacement-requests/{id}/cancel` (`FeatureFlags.sevaPeerReplacement`)
  Future<SevaResult<SevaReplacementRequestData>> cancelReplacement(
    String requestId,
  );

  /// `GET /seva/assignments/{id}/history`
  Future<SevaResult<List<AuditHistoryItem>>> fetchAssignmentHistory(
    String assignmentId,
  );
}

final sevaRepositoryProvider = Provider<SevaRepository>((ref) {
  if (AppEnv.useMock) {
    final clock = ref.watch(serverClockProvider);
    return MockSevaRepository(clock: clock.nowUtc);
  }
  return DioSevaRepository(ref.watch(dioProvider));
});

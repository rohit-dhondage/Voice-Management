import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/server_clock.dart';
import '../../../shared/models/decision_request.dart';
import '../../seva/domain/seva_models.dart';
import '../domain/im_models.dart';
import 'dio_im_repository.dart';
import 'im_dtos.dart';
import 'mock_im_repository.dart';

/// Repository contract matching the IM module in `openapi.yaml` (v0.4.0).
///
/// Non-proposed core endpoints are always available. Endpoints marked
/// `x-proposed: true` stay gated behind `FeatureFlags`.
abstract interface class ImRepository {
  // ── Non-proposed core endpoints ────────────────────────────────────────────

  /// `GET /im/dashboard`
  Future<ImResult<ImDashboardData>> fetchDashboard();

  /// `GET /seva/catalogue` (for capacity editing & assignment selection)
  Future<ImResult<List<SevaCatalogueItem>>> fetchCatalogue();

  /// `PATCH /im/seva/catalogue/{id}` (future dates only; new cap >= assigned)
  Future<ImResult<SevaCatalogueItem>> updateSevaCapacity(
    String sevaId,
    ImSevaCapacityUpdateRequestDto request,
  );

  /// `POST /im/seva/assignments`
  Future<ImResult<SevaAssignmentData>> createAssignment(
    SevaAssignmentCreateRequestDto request,
  );

  /// `PATCH /im/seva/assignments/{id}` (update or `status=RELEASED`)
  Future<ImResult<SevaAssignmentData>> updateAssignment(
    String assignmentId,
    SevaAssignmentUpdateRequestDto request,
  );

  /// `GET /im/seva/completions/pending`
  Future<ImResult<List<SevaCompletion>>> fetchPendingCompletions({
    int page = 0,
    int size = 50,
  });

  /// `POST /im/seva/completions/{id}/decision` (non-empty reason mandatory on REJECT)
  Future<ImResult<SevaCompletion>> decideCompletion(
    String completionId,
    DecisionRequestDto decision,
  );

  /// `GET /im/seva/shortages`
  Future<ImResult<List<SevaShortageItem>>> fetchShortages({
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 50,
  });

  /// `POST /im/appointments/resign`
  Future<ImResult<ImAppointmentData>> resignAppointment();

  // ── Proposed endpoints (gated behind FeatureFlags) ─────────────────────────

  /// `GET /im/seva/day?date=` (`FeatureFlags.imDayTable`)
  Future<ImResult<List<SevaAvailabilityItem>>> fetchDayTable(DateTime date);

  /// `GET /im/devotees` (`FeatureFlags.imDevoteeLookup`)
  Future<ImResult<List<ImDevoteeLookupItem>>> fetchDevotees({
    DateTime? date,
    String? sevaId,
    bool? needsSeva,
    int page = 0,
    int size = 50,
  });

  /// `POST /im/devotees/{id}/break/end` (`FeatureFlags.imDevoteeLookup`)
  Future<ImResult<void>> endDevoteeBreak(String devoteeId);

  /// `POST /im/seva/custom` (`FeatureFlags.imCustomSeva`)
  Future<ImResult<SevaCatalogueItem>> createCustomSeva(
    CustomSevaCreateRequestDto request,
  );

  /// `PATCH /im/seva/custom/{id}` (`FeatureFlags.imCustomSeva`)
  Future<ImResult<SevaCatalogueItem>> updateCustomSeva(
    String sevaId,
    CustomSevaUpdateRequestDto request,
  );

  /// `GET /im/appointments/current` (`FeatureFlags.imAppointments`)
  Future<ImResult<ImAppointmentData?>> fetchCurrentAppointment({
    String? centreId,
  });

  /// `GET /im/appointments/history` (`FeatureFlags.imAppointments`)
  Future<ImResult<List<ImAppointmentData>>> fetchAppointmentHistory({
    String? centreId,
    int page = 0,
    int size = 50,
  });

  /// `POST /im/appointments` (`FeatureFlags.imAppointments`)
  Future<ImResult<ImAppointmentData>> appointIm(
    ImAppointmentCreateRequestDto request,
  );

  /// `POST /im/appointments/{id}/terminate` (`FeatureFlags.imAppointments`)
  Future<ImResult<ImAppointmentData>> terminateAppointment(
    String appointmentId, {
    ImAppointmentTerminateRequestDto? request,
  });
}

final imRepositoryProvider = Provider<ImRepository>((ref) {
  if (AppEnv.useMock) {
    final clock = ref.watch(serverClockProvider);
    return MockImRepository(clock: clock.nowUtc);
  }
  return DioImRepository(ref.watch(dioProvider));
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/decision_request.dart';
import '../domain/preacher_models.dart';
import 'mock_preacher_repository.dart';

/// Repository contract matching the Preacher module in `openapi.yaml` (v0.2.0) strictly.
abstract interface class PreacherRepository {
  /// `GET /preacher/dashboard`
  Future<PreacherResult<PreacherDashboardData>> fetchDashboard();

  /// `GET /preacher/counselees`
  Future<PreacherResult<List<DevoteeSummary>>> fetchCounselees();

  /// `GET /preacher/centre-residents`
  Future<PreacherResult<List<DevoteeSummary>>> fetchCentreResidents();

  /// `GET /preacher/registrations/pending`
  Future<PreacherResult<List<PreacherRegistrationItem>>>
      fetchPendingRegistrations();

  /// `POST /preacher/registrations/{id}/decision`
  Future<PreacherResult<void>> decideRegistration(
    String registrationId,
    DecisionRequestDto decision,
  );

  /// `GET /preacher/requests/pending`
  Future<PreacherResult<List<PreacherRequestItem>>> fetchPendingRequests();

  /// `POST /preacher/requests/{id}/decision`
  Future<PreacherResult<PreacherRequestItem>> decideRequest(
    String requestId,
    DecisionRequestDto decision,
  );

  /// `GET /preacher/onboarding/pending` (`x-proposed: true`)
  Future<PreacherResult<List<PreacherRegistrationItem>>>
      fetchPendingOnboarding();

  /// `POST /preacher/onboarding/{id}/decision` (`x-proposed: true`)
  Future<PreacherResult<void>> decideOnboarding(
    String onboardingId,
    DecisionRequestDto decision,
  );
}

final preacherRepositoryProvider = Provider<PreacherRepository>((ref) {
  return MockPreacherRepository();
});

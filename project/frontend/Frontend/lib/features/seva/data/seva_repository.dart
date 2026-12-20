import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/seva_models.dart';
import 'mock_seva_repository.dart';
import 'seva_dtos.dart';

/// Repository contract matching the Devotee Seva module in `openapi.yaml` (v0.2.0).
abstract interface class SevaRepository {
  /// `GET /seva/catalogue`
  Future<SevaResult<List<SevaCatalogueItem>>> fetchCatalogue();

  /// `GET /seva/slots`
  Future<SevaResult<List<SevaSlot>>> fetchSlots({
    DateTime? fromDate,
    DateTime? toDate,
  });

  /// `POST /seva/requests`
  Future<SevaResult<SevaRequest>> createRequest(SevaRequestCreateDto request);

  /// `GET /seva/requests/me`
  Future<SevaResult<List<SevaRequest>>> fetchMyRequests();

  /// `PATCH /seva/requests/{id}`
  Future<SevaResult<SevaRequest>> updateRequest(
    String requestId,
    SevaRequestUpdateDto request,
  );

  /// `DELETE /seva/requests/{id}`
  Future<SevaResult<void>> withdrawRequest(String requestId);

  /// `GET /seva/roster/weekly`
  Future<SevaResult<WeeklySevaRoster>> fetchWeeklyRoster(
    DateTime weekStartDate,
  );

  /// `GET /seva/assignments/me`
  Future<SevaResult<List<SevaAssignment>>> fetchMyAssignments();

  /// `POST /seva/assignments/{id}/change-requests`
  Future<SevaResult<SevaChangeRequest>> createChangeRequest(
    String assignmentId,
    SevaAssignmentChangeRequestCreateDto request,
  );

  /// `POST /seva/assignments/{id}/completion`
  Future<SevaResult<SevaCompletion>> reportCompletion(
    String assignmentId,
    SevaCompletionReportRequestDto request,
  );

  /// `GET /seva/completions/me`
  Future<SevaResult<List<SevaCompletion>>> fetchMyCompletions();
}

final sevaRepositoryProvider = Provider<SevaRepository>((ref) {
  return MockSevaRepository();
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/decision_request.dart';
import '../../seva/domain/seva_models.dart';
import '../domain/im_models.dart';
import 'im_dtos.dart';
import 'mock_im_repository.dart';

/// Repository contract matching the IM module in `openapi.yaml` (v0.2.0) strictly.
abstract interface class ImRepository {
  /// `GET /im/dashboard`
  Future<ImResult<ImDashboardData>> fetchDashboard();

  /// `GET /im/seva/requests`
  Future<ImResult<List<SevaRequest>>> fetchRequests({String? status});

  /// `POST /im/seva/assignments`
  Future<ImResult<SevaAssignment>> createAssignment(
    SevaAssignmentCreateRequestDto request,
  );

  /// `PATCH /im/seva/assignments/{id}`
  Future<ImResult<SevaAssignment>> updateAssignment(
    String assignmentId,
    SevaAssignmentUpdateRequestDto request,
  );

  /// `GET /im/seva/slots`
  Future<ImResult<List<SevaSlot>>> fetchSlots();

  /// `PATCH /im/seva/slots/{id}`
  Future<ImResult<SevaSlot>> updateSlot(
    String slotId,
    SevaSlotUpdateRequestDto request,
  );

  /// `GET /im/seva/completions/pending`
  Future<ImResult<List<SevaCompletion>>> fetchPendingCompletions();

  /// `POST /im/seva/completions/{id}/decision`
  Future<ImResult<SevaCompletion>> decideCompletion(
    String completionId,
    DecisionRequestDto decision,
  );

  /// `GET /im/seva/change-requests`
  Future<ImResult<List<SevaChangeRequest>>> fetchChangeRequests();

  /// `POST /im/seva/change-requests/{id}/decision`
  Future<ImResult<SevaChangeRequest>> decideChangeRequest(
    String changeRequestId,
    DecisionRequestDto decision,
  );

  /// `GET /im/seva/shortages`
  Future<ImResult<List<SevaShortageItem>>> fetchShortages();

  /// `GET /im/appointments/current` (`x-proposed: true`)
  Future<ImResult<ImAppointmentData>> fetchCurrentAppointment();

  /// `GET /im/appointments/history` (`x-proposed: true`)
  Future<ImResult<List<ImAppointmentData>>> fetchAppointmentHistory();
}

final imRepositoryProvider = Provider<ImRepository>((ref) {
  return MockImRepository();
});

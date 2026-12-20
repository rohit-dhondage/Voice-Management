import '../../../core/network/app_failure.dart';
import '../../seva/domain/seva_models.dart';

/// Matches `ImDashboardData` in `openapi.yaml` (v0.2.0).
class ImDashboardData {
  const ImDashboardData({
    required this.centreId,
    required this.pendingRequestsCount,
    required this.pendingCompletionsCount,
    required this.pendingChangeRequestsCount,
    required this.activeShortagesCount,
  });

  final String centreId;
  final int pendingRequestsCount;
  final int pendingCompletionsCount;
  final int pendingChangeRequestsCount;
  final int activeShortagesCount;
}

/// Matches `SevaShortageItem` in `openapi.yaml` (v0.2.0).
class SevaShortageItem {
  const SevaShortageItem({
    required this.sevaId,
    required this.sevaName,
    required this.slot,
    required this.date,
    required this.requiredCount,
    required this.assignedCount,
    required this.shortageCount,
  });

  final String sevaId;
  final String sevaName;
  final SevaSlot slot;
  final DateTime date;
  final int requiredCount;
  final int assignedCount;
  final int shortageCount;
}

/// Matches `ImAppointmentData.status` (`x-proposed: true`).
enum ImAppointmentStatus {
  active('ACTIVE', 'Active'),
  ended('ENDED', 'Ended');

  const ImAppointmentStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Matches `ImAppointmentData` (`x-proposed: true`) in `openapi.yaml` (v0.2.0).
class ImAppointmentData {
  const ImAppointmentData({
    required this.id,
    required this.centreId,
    required this.devoteeId,
    required this.devoteeName,
    required this.status,
    required this.startedAt,
    this.endedAt,
  });

  final String id;
  final String centreId;
  final String devoteeId;
  final String devoteeName;
  final ImAppointmentStatus status;
  final DateTime startedAt;
  final DateTime? endedAt;
}

sealed class ImResult<T> {
  const ImResult();
}

final class ImSuccess<T> extends ImResult<T> {
  const ImSuccess(this.value);

  final T value;
}

final class ImError<T> extends ImResult<T> {
  const ImError(this.failure);

  final AppFailure failure;
}

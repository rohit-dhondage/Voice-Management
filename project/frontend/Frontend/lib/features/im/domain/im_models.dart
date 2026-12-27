import '../../../core/network/app_failure.dart';

/// Matches `ImDashboardData` in `openapi.yaml` (v0.4.0).
class ImDashboardData {
  const ImDashboardData({
    required this.centreId,
    required this.totalBookingsCount,
    required this.pendingReplacementsCount,
    required this.pendingCompletionsCount,
    required this.activeShortagesCount,
  });

  final String centreId;
  final int totalBookingsCount;
  final int pendingReplacementsCount;
  final int pendingCompletionsCount;
  final int activeShortagesCount;
}

/// Matches `SevaShortageItem` in `openapi.yaml` (v0.4.0).
class SevaShortageItem {
  const SevaShortageItem({
    required this.sevaId,
    required this.sevaName,
    required this.date,
    required this.requiredCount,
    required this.assignedCount,
    required this.shortageCount,
  });

  final String sevaId;
  final String sevaName;
  final DateTime date;
  final int requiredCount;
  final int assignedCount;
  final int shortageCount;
}

/// Matches `ImDevoteeLookupItem` in `openapi.yaml` (v0.4.0, proposed).
class ImDevoteeLookupItem {
  const ImDevoteeLookupItem({
    required this.id,
    required this.uniqueId,
    required this.fullName,
    required this.groupName,
    required this.onBreak,
    required this.weeklyRequired,
    required this.weeklyBooked,
    required this.weeklyVerified,
  });

  final String id;
  final String uniqueId;
  final String fullName;
  final String groupName;
  final bool onBreak;
  final int weeklyRequired;
  final int weeklyBooked;
  final int weeklyVerified;
}

/// Matches `ImAppointmentData.status` in `openapi.yaml` (v0.4.0).
enum ImAppointmentStatus {
  active('ACTIVE', 'Active'),
  ended('ENDED', 'Ended');

  const ImAppointmentStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ImAppointmentStatus fromApi(String value) {
    return ImAppointmentStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => ImAppointmentStatus.active,
    );
  }
}

/// Matches `ImAppointmentData` in `openapi.yaml` (v0.4.0).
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

import '../../../core/network/app_failure.dart';
import '../../../core/session/session_models.dart';

/// Matches `PreacherDashboardData` in `openapi.yaml` (v0.2.0).
class PreacherDashboardData {
  const PreacherDashboardData({
    required this.counseleeCount,
    required this.centreResidentCount,
    required this.pendingRegistrationsCount,
    required this.pendingRequestsCount,
  });

  final int counseleeCount;
  final int centreResidentCount;
  final int pendingRegistrationsCount;
  final int pendingRequestsCount;
}

/// Matches `DevoteeSummary` in `openapi.yaml` (v0.2.0).
class DevoteeSummary {
  const DevoteeSummary({
    required this.id,
    required this.uniqueId,
    required this.fullName,
    this.centreName,
    this.groupName,
    required this.residenceStatus,
  });

  final String id;
  final String uniqueId;
  final String fullName;
  final String? centreName;
  final String? groupName;
  final ResidenceStatus residenceStatus;
}

/// Deduplicated view combining `counselees` and `centre-residents` per SRS 3.2.
class MonitoredDevotee {
  const MonitoredDevotee({
    required this.devotee,
    required this.isCounselee,
    required this.isCentreResident,
  });

  final DevoteeSummary devotee;
  final bool isCounselee;
  final bool isCentreResident;
}

/// Matches `RegistrationSummary` in `openapi.yaml` (v0.2.0).
class PreacherRegistrationItem {
  const PreacherRegistrationItem({
    required this.id,
    required this.fullName,
    required this.email,
    required this.centreId,
    this.centreName,
    this.groupId,
    this.residenceStatus,
    required this.status,
    required this.submittedAt,
    this.isPreacherOnboarding = false,
  });

  final String id;
  final String fullName;
  final String email;
  final String centreId;
  final String? centreName;
  final String? groupId;
  final ResidenceStatus? residenceStatus;
  final String status;
  final DateTime submittedAt;
  final bool isPreacherOnboarding;
}

/// Matches `PreacherRequestData` in `openapi.yaml` (v0.2.0).
class PreacherRequestItem {
  const PreacherRequestItem({
    required this.id,
    required this.requestType,
    required this.requesterId,
    this.requesterName,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String requestType;
  final String requesterId;
  final String? requesterName;
  final String status;
  final DateTime createdAt;

  String get readableType => switch (requestType) {
        'COUNSELLOR_CHANGE' => 'Counsellor Change',
        'CENTRE_TRANSFER' => 'Centre Transfer',
        'RESIDENCE_STATUS_CHANGE' => 'Residence Status Change',
        _ => requestType.replaceAll('_', ' '),
      };
}

sealed class PreacherResult<T> {
  const PreacherResult();
}

final class PreacherSuccess<T> extends PreacherResult<T> {
  const PreacherSuccess(this.value);

  final T value;
}

final class PreacherError<T> extends PreacherResult<T> {
  const PreacherError(this.failure);

  final AppFailure failure;
}

import '../../../core/network/app_failure.dart';
import '../../../core/session/session_models.dart';

/// Relationship enum matching `GET /preacher/devotees` & `MonitoredDevoteeItem.relationship`
/// in `openapi.yaml` (v0.4.0).
enum DevoteeRelationship {
  counselee('COUNSELEE', 'Counselee'),
  resident('RESIDENT', 'Centre Resident'),
  both('BOTH', 'Counselee & Resident');

  const DevoteeRelationship(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static DevoteeRelationship fromApi(String? value) {
    return DevoteeRelationship.values.firstWhere(
      (r) => r.apiValue == value,
      orElse: () => DevoteeRelationship.counselee,
    );
  }
}

/// Matches `PreacherDashboardData` in `openapi.yaml` (v0.4.0).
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

/// Matches `DevoteeSummary` in `openapi.yaml` (v0.4.0).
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

/// Matches `MonitoredDevoteeItem` returned by `GET /preacher/devotees`
/// in `openapi.yaml` (v0.4.0).
class MonitoredDevoteeItem {
  const MonitoredDevoteeItem({
    required this.id,
    required this.uniqueId,
    required this.fullName,
    required this.centreName,
    this.groupName,
    required this.residenceStatus,
    required this.accountStatus,
    required this.relationship,
  });

  final String id;
  final String uniqueId;
  final String fullName;
  final String centreName;
  final String? groupName;
  final ResidenceStatus residenceStatus;
  final AccountStatus accountStatus;
  final DevoteeRelationship relationship;

  bool get isCounselee =>
      relationship == DevoteeRelationship.counselee ||
      relationship == DevoteeRelationship.both;

  bool get isCentreResident =>
      relationship == DevoteeRelationship.resident ||
      relationship == DevoteeRelationship.both;

  bool get isSuspended => accountStatus == AccountStatus.suspended;

  MonitoredDevoteeItem copyWith({
    ResidenceStatus? residenceStatus,
    AccountStatus? accountStatus,
  }) {
    return MonitoredDevoteeItem(
      id: id,
      uniqueId: uniqueId,
      fullName: fullName,
      centreName: centreName,
      groupName: groupName,
      residenceStatus: residenceStatus ?? this.residenceStatus,
      accountStatus: accountStatus ?? this.accountStatus,
      relationship: relationship,
    );
  }
}

/// Matches `RegistrationSummary` in `openapi.yaml` (v0.4.0).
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

/// Matches `PreacherRequestData` in `openapi.yaml` (v0.4.0).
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

/// Matches `ResidenceStatusChangeData` in `openapi.yaml` (v0.4.0).
class ResidenceStatusChangeItem {
  const ResidenceStatusChangeItem({
    required this.id,
    required this.userId,
    required this.previousStatus,
    required this.requestedStatus,
    required this.status,
    this.reason,
    this.decisionReason,
    this.reviewedAt,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final ResidenceStatus previousStatus;
  final ResidenceStatus requestedStatus;
  final String status;
  final String? reason;
  final String? decisionReason;
  final DateTime? reviewedAt;
  final DateTime createdAt;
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

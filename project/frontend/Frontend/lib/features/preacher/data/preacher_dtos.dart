import '../../../core/session/session_models.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/preacher_models.dart';

/// DTO parsers & request payloads matching Preacher schemas in `openapi.yaml` (v0.4.0).
abstract final class PreacherDashboardDataDto {
  static PreacherDashboardData fromJson(Map<String, dynamic> json) {
    return PreacherDashboardData(
      counseleeCount: (json['counseleeCount'] as num?)?.toInt() ?? 0,
      centreResidentCount: (json['centreResidentCount'] as num?)?.toInt() ?? 0,
      pendingRegistrationsCount:
          (json['pendingRegistrationsCount'] as num?)?.toInt() ?? 0,
      pendingRequestsCount:
          (json['pendingRequestsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

abstract final class DevoteeSummaryDto {
  static DevoteeSummary fromJson(Map<String, dynamic> json) {
    return DevoteeSummary(
      id: json['id'] as String,
      uniqueId: json['uniqueId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      centreName: json['centreName'] as String?,
      groupName: json['groupName'] as String?,
      residenceStatus: ResidenceStatus.fromApi(
        json['residenceStatus'] as String? ?? 'ACTIVE_RESIDENT',
      ),
    );
  }
}

abstract final class MonitoredDevoteeItemDto {
  static MonitoredDevoteeItem fromJson(Map<String, dynamic> json) {
    return MonitoredDevoteeItem(
      id: json['id'] as String,
      uniqueId: json['uniqueId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      centreName: json['centreName'] as String? ?? '',
      groupName: json['groupName'] as String?,
      residenceStatus: ResidenceStatus.fromApi(
        json['residenceStatus'] as String? ?? 'ACTIVE_RESIDENT',
      ),
      accountStatus: AccountStatus.fromApi(
        json['accountStatus'] as String? ?? 'ACTIVE',
      ),
      relationship: DevoteeRelationship.fromApi(
        json['relationship'] as String?,
      ),
    );
  }
}

abstract final class PreacherRegistrationItemDto {
  static PreacherRegistrationItem fromJson(
    Map<String, dynamic> json, {
    bool isPreacherOnboarding = false,
  }) {
    final resStatusRaw = json['residenceStatus'] as String?;
    return PreacherRegistrationItem(
      id: json['id'] as String,
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      centreId: json['centreId'] as String? ?? '',
      centreName: json['centreName'] as String?,
      groupId: json['groupId'] as String?,
      residenceStatus:
          resStatusRaw == null ? null : ResidenceStatus.fromApi(resStatusRaw),
      status: json['status'] as String? ?? 'PENDING',
      submittedAt: AppDateTimeUtils.parseUtcTimestamp(
        json['submittedAt'] as String,
      ),
      isPreacherOnboarding: isPreacherOnboarding,
    );
  }
}

abstract final class PreacherRequestItemDto {
  static PreacherRequestItem fromJson(Map<String, dynamic> json) {
    return PreacherRequestItem(
      id: json['id'] as String,
      requestType: json['requestType'] as String? ?? '',
      requesterId: json['requesterId'] as String? ?? '',
      requesterName: json['requesterName'] as String?,
      status: json['status'] as String? ?? 'PENDING',
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
    );
  }
}

/// Request DTO matching `SuspendDevoteeRequest` in `openapi.yaml` (v0.4.0).
class SuspendDevoteeRequestDto {
  const SuspendDevoteeRequestDto({required this.reason});

  final String reason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'reason': reason.trim(),
      };
}

/// Request DTO matching `DirectResidenceStatusRequest` in `openapi.yaml` (v0.4.0).
class DirectResidenceStatusRequestDto {
  const DirectResidenceStatusRequestDto({
    required this.residenceStatus,
    this.reason,
  });

  final ResidenceStatus residenceStatus;
  final String? reason;

  Map<String, dynamic> toJson() {
    final trimmed = reason?.trim();
    return <String, dynamic>{
      'residenceStatus': residenceStatus.apiValue,
      if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
    };
  }
}

/// Request DTO matching `GroupPromotionRequest` in `openapi.yaml` (v0.4.0).
class GroupPromotionRequestDto {
  const GroupPromotionRequestDto({
    required this.targetGroupId,
    this.reason,
  });

  final String targetGroupId;
  final String? reason;

  Map<String, dynamic> toJson() {
    final trimmed = reason?.trim();
    return <String, dynamic>{
      'targetGroupId': targetGroupId,
      if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
    };
  }
}

/// Response DTO matching `ResidenceStatusChangeData` in `openapi.yaml` (v0.4.0).
abstract final class ResidenceStatusChangeItemDto {
  static ResidenceStatusChangeItem fromJson(Map<String, dynamic> json) {
    final reviewedRaw = json['reviewedAt'] as String?;
    return ResidenceStatusChangeItem(
      id: json['id'] as String,
      userId: json['userId'] as String? ?? '',
      previousStatus: ResidenceStatus.fromApi(
        json['previousStatus'] as String? ?? 'ACTIVE_RESIDENT',
      ),
      requestedStatus: ResidenceStatus.fromApi(
        json['requestedStatus'] as String? ?? 'ACTIVE_RESIDENT',
      ),
      status: json['status'] as String? ?? 'PENDING',
      reason: json['reason'] as String?,
      decisionReason: json['decisionReason'] as String?,
      reviewedAt: reviewedRaw == null
          ? null
          : AppDateTimeUtils.parseUtcTimestamp(reviewedRaw),
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
    );
  }
}

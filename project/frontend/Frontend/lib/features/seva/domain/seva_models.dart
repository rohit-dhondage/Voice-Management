import '../../../core/network/app_failure.dart';

/// Exact status enum from `SevaRequestData.status` in `openapi.yaml` (v0.2.0).
enum SevaRequestStatus {
  pending('PENDING', 'Pending'),
  assigned('ASSIGNED', 'Assigned'),
  alternativeSevaAssigned('ALTERNATIVE_SEVA_ASSIGNED', 'Alternative Assigned'),
  rejected('REJECTED', 'Rejected'),
  withdrawn('WITHDRAWN', 'Withdrawn');

  const SevaRequestStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Exact status enum from `SevaAssignmentData.status` in `openapi.yaml` (v0.2.0).
enum SevaAssignmentStatus {
  assigned('ASSIGNED', 'Assigned'),
  completedReported('COMPLETED_REPORTED', 'Completion Reported'),
  verified('VERIFIED', 'Verified'),
  rejected('REJECTED', 'Rejected'),
  cancelled('CANCELLED', 'Cancelled');

  const SevaAssignmentStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// All 7 confirmed verification statuses from `SevaCompletionData.verificationStatus`.
enum SevaVerificationStatus {
  notReported('NOT_REPORTED', 'Not Reported'),
  awaitingVerification('AWAITING_VERIFICATION', 'Awaiting Verification'),
  verified('VERIFIED', 'Verified'),
  rejected('REJECTED', 'Rejected'),
  lateAwaitingVerification(
    'LATE_AWAITING_VERIFICATION',
    'Late – Awaiting Verification',
  ),
  lateVerified('LATE_VERIFIED', 'Late – Verified'),
  lateRejected('LATE_REJECTED', 'Late – Rejected');

  const SevaVerificationStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class SevaCatalogueItem {
  const SevaCatalogueItem({
    required this.id,
    required this.name,
    this.description,
    required this.active,
  });

  final String id;
  final String name;
  final String? description;
  final bool active;
}

class SevaSlot {
  const SevaSlot({
    required this.id,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.capacity,
    this.assignedCount,
    required this.active,
  });

  final String id;
  final String name;
  final String startTime;
  final String endTime;
  final int? capacity;
  final int? assignedCount;
  final bool active;

  int? get vacantCount {
    if (capacity == null || assignedCount == null) return null;
    return (capacity! - assignedCount!).clamp(0, capacity!);
  }
}

class SevaRequest {
  const SevaRequest({
    required this.id,
    required this.devoteeId,
    required this.devoteeName,
    required this.sevaId,
    required this.sevaName,
    required this.slotId,
    required this.slotName,
    required this.requestedDate,
    required this.status,
    this.remarks,
    required this.createdAt,
  });

  final String id;
  final String devoteeId;
  final String devoteeName;
  final String sevaId;
  final String sevaName;
  final String slotId;
  final String slotName;
  final DateTime requestedDate;
  final SevaRequestStatus status;
  final String? remarks;
  final DateTime createdAt;

  bool get canModify => status == SevaRequestStatus.pending;
}

class SevaAssignment {
  const SevaAssignment({
    required this.id,
    required this.devoteeId,
    required this.devoteeName,
    required this.sevaId,
    required this.sevaName,
    required this.assignmentDate,
    required this.slot,
    required this.status,
  });

  final String id;
  final String devoteeId;
  final String devoteeName;
  final String sevaId;
  final String sevaName;
  final DateTime assignmentDate;
  final SevaSlot slot;
  final SevaAssignmentStatus status;

  /// Returns prescribed IST offering notification window label if applicable.
  ///
  /// TODO: Boundary inclusivity rules are still TBD in `openapi.yaml`.
  String? get offeringNotificationWindow {
    final lower = sevaName.toLowerCase();
    if (lower.contains('morning offering')) {
      return '5:00 AM – 10:00 AM IST';
    }
    if (lower.contains('noon offering')) {
      return '11:00 AM – 3:00 PM IST';
    }
    if (lower.contains('evening offering')) {
      return '5:00 PM – 9:00 PM IST';
    }
    return null;
  }
}

class WeeklySevaRoster {
  const WeeklySevaRoster({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.assignments,
  });

  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final List<SevaAssignment> assignments;
}

class SevaChangeRequest {
  const SevaChangeRequest({
    required this.id,
    required this.assignmentId,
    required this.devoteeId,
    this.requestedSlotId,
    this.requestedDate,
    required this.status,
    required this.reason,
    this.decisionReason,
    required this.createdAt,
  });

  final String id;
  final String assignmentId;
  final String devoteeId;
  final String? requestedSlotId;
  final DateTime? requestedDate;
  final String status;
  final String reason;
  final String? decisionReason;
  final DateTime createdAt;
}

class SevaCompletion {
  const SevaCompletion({
    required this.id,
    required this.assignmentId,
    required this.completed,
    required this.reportedAt,
    required this.verificationStatus,
    this.remarks,
    this.rejectionReason,
  });

  final String id;
  final String assignmentId;
  final bool completed;
  final DateTime reportedAt;
  final SevaVerificationStatus verificationStatus;
  final String? remarks;
  final String? rejectionReason;

  bool get isRejected =>
      verificationStatus == SevaVerificationStatus.rejected ||
      verificationStatus == SevaVerificationStatus.lateRejected;
}

sealed class SevaResult<T> {
  const SevaResult();
}

final class SevaSuccess<T> extends SevaResult<T> {
  const SevaSuccess(this.value);

  final T value;
}

final class SevaError<T> extends SevaResult<T> {
  const SevaError(this.failure);

  final AppFailure failure;
}

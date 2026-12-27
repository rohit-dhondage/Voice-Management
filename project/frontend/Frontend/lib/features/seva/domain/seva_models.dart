import '../../../core/network/app_failure.dart';

/// Exact merged 9-value enum from `SevaAssignmentData.status` in `openapi.yaml` (v0.4.0).
enum SevaAssignmentDataStatus {
  assigned('ASSIGNED', 'Assigned'),
  notReported('NOT_REPORTED', 'Not Reported'),
  awaitingVerification('AWAITING_VERIFICATION', 'Awaiting Verification'),
  verified('VERIFIED', 'Verified'),
  rejected('REJECTED', 'Rejected'),
  lateAwaitingVerification(
    'LATE_AWAITING_VERIFICATION',
    'Late – Awaiting Verification',
  ),
  lateVerified('LATE_VERIFIED', 'Late – Verified'),
  lateRejected('LATE_REJECTED', 'Late – Rejected'),
  released('RELEASED', 'Released');

  const SevaAssignmentDataStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SevaAssignmentDataStatus fromApi(String value) {
    return SevaAssignmentDataStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => SevaAssignmentDataStatus.assigned,
    );
  }

  bool get canReportCompletion =>
      this == SevaAssignmentDataStatus.assigned ||
      this == SevaAssignmentDataStatus.notReported ||
      this == SevaAssignmentDataStatus.rejected ||
      this == SevaAssignmentDataStatus.lateRejected;

  bool get canRequestReplacement => this == SevaAssignmentDataStatus.assigned;

  bool get isRejected =>
      this == SevaAssignmentDataStatus.rejected ||
      this == SevaAssignmentDataStatus.lateRejected;

  bool get isVerified =>
      this == SevaAssignmentDataStatus.verified ||
      this == SevaAssignmentDataStatus.lateVerified;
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

  static SevaVerificationStatus fromApi(String value) {
    return SevaVerificationStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => SevaVerificationStatus.awaitingVerification,
    );
  }
}

/// Exact enum from `SevaWeekStatusData.status` in `openapi.yaml` (v0.4.0, proposed).
enum SevaWeekStatus {
  upcoming('UPCOMING', 'Upcoming'),
  requestsOpen('REQUESTS_OPEN', 'Booking Open'),
  ongoing('ONGOING', 'Ongoing'),
  locked('LOCKED', 'Locked');

  const SevaWeekStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SevaWeekStatus fromApi(String value) {
    return SevaWeekStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => SevaWeekStatus.upcoming,
    );
  }
}

/// Exact enum from `SevaAvailabilityItem.notBookableReasonCode` in `openapi.yaml` (v0.4.0).
enum SevaNotBookableReason {
  full('FULL', 'Slot is full'),
  frequencyLimitReached(
    'FREQUENCY_LIMIT_REACHED',
    'Weekly centre limit reached',
  ),
  alreadyBookedByYou('ALREADY_BOOKED_BY_YOU', 'Already booked by you'),
  datePassed('DATE_PASSED', 'Date has passed'),
  weekNotOpen('WEEK_NOT_OPEN', 'Booking window not open'),
  onBreak('ON_BREAK', 'Paused while On Break');

  const SevaNotBookableReason(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SevaNotBookableReason? fromApi(String? value) {
    if (value == null) return null;
    for (final reason in SevaNotBookableReason.values) {
      if (reason.apiValue == value) return reason;
    }
    return null;
  }
}

/// Exact enum from `SevaReplacementRequestData.status` in `openapi.yaml` (v0.4.0).
enum SevaReplacementStatus {
  pending('PENDING', 'Pending'),
  accepted('ACCEPTED', 'Accepted'),
  rejected('REJECTED', 'Rejected'),
  cancelled('CANCELLED', 'Cancelled'),
  expired('EXPIRED', 'Expired'),
  closed('CLOSED', 'Closed');

  const SevaReplacementStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SevaReplacementStatus fromApi(String value) {
    return SevaReplacementStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => SevaReplacementStatus.pending,
    );
  }
}

/// Exact offering window type from `SevaCatalogueItem.offeringWindow.type`.
enum SevaOfferingWindowType {
  morningOffering('MORNING_OFFERING', 'Morning Offering'),
  noonOffering('NOON_OFFERING', 'Noon Offering'),
  eveningOffering('EVENING_OFFERING', 'Evening Offering');

  const SevaOfferingWindowType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SevaOfferingWindowType? fromApi(String? value) {
    if (value == null) return null;
    for (final type in SevaOfferingWindowType.values) {
      if (type.apiValue == value) return type;
    }
    return null;
  }
}

class SevaFrequencyLimit {
  const SevaFrequencyLimit({
    required this.scope,
    required this.maxDaysPerWeek,
  });

  final String scope;
  final int maxDaysPerWeek;
}

class SevaOfferingWindow {
  const SevaOfferingWindow({
    required this.type,
    required this.startTimeIst,
    required this.endTimeIst,
  });

  final SevaOfferingWindowType type;
  final String startTimeIst;
  final String endTimeIst;

  /// Human-readable inclusive IST window label driven strictly by the API.
  String get displayRangeIst => '$startTimeIst – $endTimeIst IST (inclusive)';
}

/// Matches `SevaCatalogueItem` in `openapi.yaml` (v0.4.0).
class SevaCatalogueItem {
  const SevaCatalogueItem({
    required this.id,
    required this.name,
    this.description,
    required this.capacityPerDay,
    this.frequencyLimit,
    this.offeringWindow,
    this.groupEligibility = const <String>[],
    this.isCustom = false,
    this.activeDates,
    required this.active,
  });

  final String id;
  final String name;
  final String? description;
  final int capacityPerDay;
  final SevaFrequencyLimit? frequencyLimit;
  final SevaOfferingWindow? offeringWindow;
  final List<String> groupEligibility;
  final bool isCustom;
  final List<DateTime>? activeDates;
  final bool active;
}

/// Matches `SevaWeekStatusData` in `openapi.yaml` (v0.4.0, proposed).
class SevaWeekStatusData {
  const SevaWeekStatusData({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.status,
    required this.opensAtUtc,
    required this.locksAtUtc,
  });

  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final SevaWeekStatus status;
  final DateTime opensAtUtc;
  final DateTime locksAtUtc;
}

/// Matches `SevaAvailabilityItem` in `openapi.yaml` (v0.4.0, proposed).
class SevaAvailabilityItem {
  const SevaAvailabilityItem({
    required this.sevaId,
    required this.sevaName,
    required this.date,
    required this.capacity,
    required this.assignedDevoteeNames,
    required this.vacantCount,
    required this.heldByMe,
    required this.bookable,
    this.notBookableReasonCode,
  });

  final String sevaId;
  final String sevaName;
  final DateTime date;
  final int capacity;
  final List<String> assignedDevoteeNames;

  /// Server-authoritative vacant count (never recomputed client-side).
  final int vacantCount;
  final bool heldByMe;
  final bool bookable;
  final SevaNotBookableReason? notBookableReasonCode;
}

/// Matches `SevaWeeklyProgressData` in `openapi.yaml` (v0.4.0, proposed).
class SevaWeeklyProgressData {
  const SevaWeeklyProgressData({
    required this.weekStartDate,
    required this.requiredCount,
    required this.bookedCount,
    required this.awaitingVerificationCount,
    required this.verifiedCount,
    required this.remainingCount,
    required this.minimumPaused,
  });

  final DateTime weekStartDate;
  final int requiredCount;
  final int bookedCount;
  final int awaitingVerificationCount;
  final int verifiedCount;
  final int remainingCount;
  final bool minimumPaused;
}

/// Matches `SevaAssignmentData` in `openapi.yaml` (v0.4.0).
class SevaAssignmentData {
  const SevaAssignmentData({
    required this.id,
    required this.devoteeId,
    required this.devoteeName,
    required this.sevaId,
    required this.sevaName,
    required this.assignmentDate,
    required this.status,
  });

  final String id;
  final String devoteeId;
  final String devoteeName;
  final String sevaId;
  final String sevaName;
  final DateTime assignmentDate;
  final SevaAssignmentDataStatus status;
}

/// Matches `WeeklySevaRosterCell` in `openapi.yaml` (v0.4.0).
class WeeklySevaRosterCell {
  const WeeklySevaRosterCell({
    required this.sevaId,
    required this.sevaName,
    required this.date,
    required this.capacity,
    required this.vacantCount,
    required this.assignments,
  });

  final String sevaId;
  final String sevaName;
  final DateTime date;
  final int capacity;

  /// Server-authoritative vacant count (never recomputed client-side).
  final int vacantCount;
  final List<SevaAssignmentData> assignments;
}

/// Matches `WeeklySevaRosterData` in `openapi.yaml` (v0.4.0).
class WeeklySevaRosterData {
  const WeeklySevaRosterData({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.cells,
  });

  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final List<WeeklySevaRosterCell> cells;
}

/// Matches `SevaReplacementRequestData` in `openapi.yaml` (v0.4.0, proposed).
class SevaReplacementRequestData {
  const SevaReplacementRequestData({
    required this.id,
    required this.assignmentId,
    required this.sevaName,
    required this.assignmentDate,
    required this.senderId,
    required this.senderName,
    required this.recipientId,
    required this.recipientName,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String assignmentId;
  final String sevaName;
  final DateTime assignmentDate;
  final String senderId;
  final String senderName;
  final String recipientId;
  final String recipientName;
  final SevaReplacementStatus status;
  final DateTime createdAt;
}

/// Lightweight eligible devotee summary for peer replacement requests.
class SevaReplacementCandidate {
  const SevaReplacementCandidate({
    required this.id,
    required this.uniqueId,
    required this.fullName,
    required this.groupName,
  });

  final String id;
  final String uniqueId;
  final String fullName;
  final String groupName;
}

/// Matches `SevaCompletionData` in `openapi.yaml` (v0.4.0).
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

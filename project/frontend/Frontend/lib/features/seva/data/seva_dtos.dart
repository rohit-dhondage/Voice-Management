import '../../../core/utils/date_time_utils.dart';
import '../domain/seva_models.dart';

/// Request DTO matching `SevaBookingCreateRequest` in `openapi.yaml` (v0.4.0).
class SevaBookingCreateRequestDto {
  const SevaBookingCreateRequestDto({
    required this.sevaId,
    required this.date,
  });

  final String sevaId;
  final DateTime date;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'sevaId': sevaId,
        'date': AppDateTimeUtils.formatDateForApi(date),
      };
}

/// Request DTO matching `SevaCompletionReportRequest` in `openapi.yaml` (v0.4.0).
class SevaCompletionReportRequestDto {
  const SevaCompletionReportRequestDto({
    required this.completed,
    this.remarks,
  });

  final bool completed;
  final String? remarks;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'completed': completed,
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

/// Request DTO matching `SevaReplacementRequestCreate` in `openapi.yaml` (v0.4.0).
class SevaReplacementRequestCreateDto {
  const SevaReplacementRequestCreateDto({required this.recipientIds});

  final List<String> recipientIds;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'recipientIds': recipientIds,
      };
}

/// DTO parser matching `SevaCatalogueItem`.
class SevaCatalogueItemDto {
  static SevaCatalogueItem fromJson(Map<String, dynamic> json) {
    final freqRaw = json['frequencyLimit'] as Map<String, dynamic>?;
    final windowRaw = json['offeringWindow'] as Map<String, dynamic>?;
    final windowType = SevaOfferingWindowType.fromApi(
      windowRaw?['type'] as String?,
    );
    final rawDates = json['activeDates'] as List<dynamic>?;
    final rawGroups = json['groupEligibility'] as List<dynamic>?;

    return SevaCatalogueItem(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      capacityPerDay: json['capacityPerDay'] as int? ?? 1,
      frequencyLimit: freqRaw == null
          ? null
          : SevaFrequencyLimit(
              scope: freqRaw['scope'] as String? ?? 'CENTRE',
              maxDaysPerWeek: freqRaw['maxDaysPerWeek'] as int? ?? 1,
            ),
      offeringWindow: (windowRaw != null && windowType != null)
          ? SevaOfferingWindow(
              type: windowType,
              startTimeIst: windowRaw['startTimeIst'] as String? ?? '',
              endTimeIst: windowRaw['endTimeIst'] as String? ?? '',
            )
          : null,
      groupEligibility: rawGroups == null
          ? const <String>[]
          : rawGroups.whereType<String>().toList(growable: false),
      isCustom: json['isCustom'] as bool? ?? false,
      activeDates: rawDates
          ?.whereType<String>()
          .map(AppDateTimeUtils.parseApiDate)
          .toList(growable: false),
      active: json['active'] as bool? ?? true,
    );
  }
}

/// DTO parser matching `SevaWeekStatusData` (with live-backend compatibility).
class SevaWeekStatusDataDto {
  static SevaWeekStatusData fromJson(Map<String, dynamic> json) {
    final opensRaw = json['opensAtUtc'] as String?;
    final locksRaw = json['locksAtUtc'] as String?;
    final opensAt = opensRaw != null
        ? AppDateTimeUtils.parseUtcTimestamp(opensRaw)
        : DateTime.now().toUtc();
    final rawStatus = json['status'] as String?;
    final isOpen = json['open'] as bool?;
    final status = rawStatus != null
        ? SevaWeekStatus.fromApi(rawStatus)
        : (isOpen == true
            ? SevaWeekStatus.requestsOpen
            : SevaWeekStatus.upcoming);
    final weekEnd = AppDateTimeUtils.parseApiDate(
      json['weekEndDate'] as String,
    );
    return SevaWeekStatusData(
      weekStartDate: AppDateTimeUtils.parseApiDate(
        json['weekStartDate'] as String,
      ),
      weekEndDate: weekEnd,
      status: status,
      opensAtUtc: opensAt,
      locksAtUtc: locksRaw != null
          ? AppDateTimeUtils.parseUtcTimestamp(locksRaw)
          : weekEnd.toUtc(),
    );
  }
}

/// DTO parser matching `SevaAvailabilityItem` (with live-backend compatibility).
class SevaAvailabilityItemDto {
  static SevaAvailabilityItem fromJson(Map<String, dynamic> json) {
    final names = json['assignedDevoteeNames'] as List<dynamic>? ?? const [];
    final rawDate = json['date'] as String?;
    return SevaAvailabilityItem(
      sevaId: json['sevaId'] as String,
      sevaName: json['sevaName'] as String,
      date: rawDate != null
          ? AppDateTimeUtils.parseApiDate(rawDate)
          : () {
              final ist = DateTime.now().toUtc().add(AppDateTimeUtils.istOffset);
              return DateTime(ist.year, ist.month, ist.day);
            }(),
      capacity: (json['capacity'] ?? json['capacityPerDay'] ?? 0) as int,
      assignedDevoteeNames: names.whereType<String>().toList(growable: false),
      vacantCount:
          (json['vacantCount'] ?? json['remainingSpots'] ?? 0) as int,
      heldByMe: (json['heldByMe'] ?? json['bookedByMe'] ?? false) as bool,
      bookable: (json['bookable'] ?? json['availableToBook'] ?? false) as bool,
      notBookableReasonCode: SevaNotBookableReason.fromApi(
        json['notBookableReasonCode'] as String?,
      ),
    );
  }
}

/// DTO parser matching `SevaWeeklyProgressData` (with live-backend compatibility).
class SevaWeeklyProgressDataDto {
  static SevaWeeklyProgressData fromJson(Map<String, dynamic> json) {
    return SevaWeeklyProgressData(
      weekStartDate: AppDateTimeUtils.parseApiDate(
        json['weekStartDate'] as String,
      ),
      requiredCount:
          (json['requiredCount'] ?? json['minimumRequired'] ?? 0) as int,
      bookedCount: (json['bookedCount'] ??
              json['completedOrReportedCount'] ??
              0) as int,
      awaitingVerificationCount:
          json['awaitingVerificationCount'] as int? ?? 0,
      verifiedCount: json['verifiedCount'] as int? ?? 0,
      remainingCount:
          (json['remainingCount'] ?? json['remainingRequired'] ?? 0) as int,
      minimumPaused: (json['minimumPaused'] ??
              json['minimumSkippedDueToBreak'] ??
              false) as bool,
    );
  }
}

/// DTO parser matching `SevaAssignmentData`.
class SevaAssignmentDataDto {
  static SevaAssignmentData fromJson(Map<String, dynamic> json) {
    return SevaAssignmentData(
      id: json['id'] as String,
      devoteeId: json['devoteeId'] as String,
      devoteeName: json['devoteeName'] as String,
      sevaId: json['sevaId'] as String,
      sevaName: json['sevaName'] as String,
      assignmentDate: AppDateTimeUtils.parseApiDate(
        json['assignmentDate'] as String,
      ),
      status: SevaAssignmentDataStatus.fromApi(json['status'] as String),
    );
  }
}

/// DTO parser matching `WeeklySevaRosterData`.
class WeeklySevaRosterDataDto {
  static WeeklySevaRosterData fromJson(Map<String, dynamic> json) {
    final rawCells = json['cells'] as List<dynamic>? ?? const <dynamic>[];
    final cells = rawCells
        .whereType<Map<String, dynamic>>()
        .map((cell) {
          final rawAssignments =
              cell['assignments'] as List<dynamic>? ?? const <dynamic>[];
          return WeeklySevaRosterCell(
            sevaId: cell['sevaId'] as String,
            sevaName: cell['sevaName'] as String,
            date: AppDateTimeUtils.parseApiDate(cell['date'] as String),
            capacity: cell['capacity'] as int? ?? 0,
            vacantCount: cell['vacantCount'] as int? ?? 0,
            assignments: rawAssignments
                .whereType<Map<String, dynamic>>()
                .map(SevaAssignmentDataDto.fromJson)
                .toList(growable: false),
          );
        })
        .toList(growable: false);

    return WeeklySevaRosterData(
      weekStartDate: AppDateTimeUtils.parseApiDate(
        json['weekStartDate'] as String,
      ),
      weekEndDate: AppDateTimeUtils.parseApiDate(
        json['weekEndDate'] as String,
      ),
      cells: cells,
    );
  }
}

/// DTO parser matching `SevaCompletionData`.
class SevaCompletionDataDto {
  static SevaCompletion fromJson(Map<String, dynamic> json) {
    return SevaCompletion(
      id: json['id'] as String,
      assignmentId: json['assignmentId'] as String,
      completed: json['completed'] as bool? ?? true,
      reportedAt: AppDateTimeUtils.parseUtcTimestamp(
        json['reportedAt'] as String,
      ),
      verificationStatus: SevaVerificationStatus.fromApi(
        json['verificationStatus'] as String,
      ),
      remarks: json['remarks'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
    );
  }
}

/// DTO parser matching `SevaReplacementRequestData`.
class SevaReplacementRequestDataDto {
  static SevaReplacementRequestData fromJson(Map<String, dynamic> json) {
    return SevaReplacementRequestData(
      id: json['id'] as String,
      assignmentId: json['assignmentId'] as String,
      sevaName: json['sevaName'] as String,
      assignmentDate: AppDateTimeUtils.parseApiDate(
        json['assignmentDate'] as String,
      ),
      senderId: json['senderId'] as String,
      senderName: json['senderName'] as String,
      recipientId: json['recipientId'] as String,
      recipientName: json['recipientName'] as String,
      status: SevaReplacementStatus.fromApi(json['status'] as String),
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
    );
  }
}

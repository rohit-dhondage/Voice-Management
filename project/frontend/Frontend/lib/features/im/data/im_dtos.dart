import '../../../core/utils/date_time_utils.dart';
import '../domain/im_models.dart';

/// Matches `SevaAssignmentCreateRequest` in `openapi.yaml` (v0.4.0).
class SevaAssignmentCreateRequestDto {
  const SevaAssignmentCreateRequestDto({
    required this.devoteeId,
    required this.sevaId,
    required this.assignmentDate,
    this.overrideFrequencyLimit = false,
    this.overrideReason,
  });

  final String devoteeId;
  final String sevaId;
  final DateTime assignmentDate;
  final bool overrideFrequencyLimit;
  final String? overrideReason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'devoteeId': devoteeId,
        'sevaId': sevaId,
        'assignmentDate': AppDateTimeUtils.formatDateForApi(assignmentDate),
        'overrideFrequencyLimit': overrideFrequencyLimit,
        if (overrideReason != null && overrideReason!.trim().isNotEmpty)
          'overrideReason': overrideReason!.trim(),
      };
}

/// Matches `SevaAssignmentUpdateRequest` in `openapi.yaml` (v0.4.0).
class SevaAssignmentUpdateRequestDto {
  const SevaAssignmentUpdateRequestDto({
    this.devoteeId,
    this.assignmentDate,
    this.status,
  });

  final String? devoteeId;
  final DateTime? assignmentDate;

  /// `ASSIGNED` or `RELEASED`.
  final String? status;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (devoteeId != null) 'devoteeId': devoteeId,
        if (assignmentDate != null)
          'assignmentDate': AppDateTimeUtils.formatDateForApi(assignmentDate!),
        if (status != null) 'status': status,
      };
}

/// Matches `ImSevaCapacityUpdateRequest` in `openapi.yaml` (v0.4.0).
class ImSevaCapacityUpdateRequestDto {
  const ImSevaCapacityUpdateRequestDto({required this.capacityPerDay});

  final int capacityPerDay;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'capacityPerDay': capacityPerDay,
      };
}

/// Matches `CustomSevaCreateRequest` in `openapi.yaml` (v0.4.0, proposed).
class CustomSevaCreateRequestDto {
  const CustomSevaCreateRequestDto({
    required this.name,
    required this.dates,
    required this.capacity,
  });

  final String name;
  final List<DateTime> dates;
  final int capacity;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        'dates': dates.map(AppDateTimeUtils.formatDateForApi).toList(),
        'capacity': capacity,
      };
}

/// Matches `CustomSevaUpdateRequest` in `openapi.yaml` (v0.4.0, proposed).
class CustomSevaUpdateRequestDto {
  const CustomSevaUpdateRequestDto({
    this.name,
    this.dates,
    this.capacity,
    this.active,
  });

  final String? name;
  final List<DateTime>? dates;
  final int? capacity;
  final bool? active;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (name != null) 'name': name!.trim(),
        if (dates != null)
          'dates': dates!.map(AppDateTimeUtils.formatDateForApi).toList(),
        if (capacity != null) 'capacity': capacity,
        if (active != null) 'active': active,
      };
}

/// Matches `ImAppointmentCreateRequest` in `openapi.yaml` (v0.4.0, proposed).
class ImAppointmentCreateRequestDto {
  const ImAppointmentCreateRequestDto({
    required this.centreId,
    required this.devoteeId,
    this.notes,
  });

  final String centreId;
  final String devoteeId;
  final String? notes;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'centreId': centreId,
        'devoteeId': devoteeId,
        if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
      };
}

/// Matches `ImAppointmentTerminateRequest` in `openapi.yaml` (v0.4.0, proposed).
class ImAppointmentTerminateRequestDto {
  const ImAppointmentTerminateRequestDto({this.reason});

  final String? reason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (reason != null && reason!.trim().isNotEmpty)
          'reason': reason!.trim(),
      };
}

/// DTO parsers for IM v0.4.0 response schemas.
class ImDashboardDataDto {
  static ImDashboardData fromJson(Map<String, dynamic> json) {
    return ImDashboardData(
      centreId: json['centreId'] as String? ?? '',
      totalBookingsCount: json['totalBookingsCount'] as int? ?? 0,
      pendingReplacementsCount: json['pendingReplacementsCount'] as int? ?? 0,
      pendingCompletionsCount: json['pendingCompletionsCount'] as int? ?? 0,
      activeShortagesCount: json['activeShortagesCount'] as int? ?? 0,
    );
  }
}

class SevaShortageItemDto {
  static SevaShortageItem fromJson(Map<String, dynamic> json) {
    return SevaShortageItem(
      sevaId: json['sevaId'] as String,
      sevaName: json['sevaName'] as String,
      date: AppDateTimeUtils.parseApiDate(json['date'] as String),
      requiredCount: json['requiredCount'] as int? ?? 0,
      assignedCount: json['assignedCount'] as int? ?? 0,
      shortageCount: json['shortageCount'] as int? ?? 0,
    );
  }
}

class ImDevoteeLookupItemDto {
  static ImDevoteeLookupItem fromJson(Map<String, dynamic> json) {
    return ImDevoteeLookupItem(
      id: json['id'] as String,
      uniqueId: json['uniqueId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      groupName: json['groupName'] as String? ?? '',
      onBreak: json['onBreak'] as bool? ?? false,
      weeklyRequired: json['weeklyRequired'] as int? ?? 0,
      weeklyBooked: json['weeklyBooked'] as int? ?? 0,
      weeklyVerified: json['weeklyVerified'] as int? ?? 0,
    );
  }
}

class ImAppointmentDataDto {
  static ImAppointmentData fromJson(Map<String, dynamic> json) {
    return ImAppointmentData(
      id: json['id'] as String,
      centreId: json['centreId'] as String? ?? '',
      devoteeId: json['devoteeId'] as String,
      devoteeName: json['devoteeName'] as String? ?? '',
      status: ImAppointmentStatus.fromApi(json['status'] as String),
      startedAt: AppDateTimeUtils.parseUtcTimestamp(
        json['startedAt'] as String,
      ),
      endedAt: json['endedAt'] != null
          ? AppDateTimeUtils.parseUtcTimestamp(json['endedAt'] as String)
          : null,
    );
  }
}

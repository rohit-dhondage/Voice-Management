import '../../../core/utils/date_time_utils.dart';

/// Matches `SevaAssignmentCreateRequest` in `openapi.yaml` (v0.2.0).
class SevaAssignmentCreateRequestDto {
  const SevaAssignmentCreateRequestDto({
    required this.devoteeId,
    required this.sevaId,
    required this.slotId,
    required this.assignmentDate,
    this.requestId,
  });

  final String devoteeId;
  final String sevaId;
  final String slotId;
  final DateTime assignmentDate;
  final String? requestId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'devoteeId': devoteeId,
        'sevaId': sevaId,
        'slotId': slotId,
        'assignmentDate': AppDateTimeUtils.formatDateForApi(assignmentDate),
        if (requestId != null) 'requestId': requestId,
      };
}

/// Matches `SevaAssignmentUpdateRequest` in `openapi.yaml` (v0.2.0).
class SevaAssignmentUpdateRequestDto {
  const SevaAssignmentUpdateRequestDto({
    this.devoteeId,
    this.slotId,
    this.assignmentDate,
    this.status,
  });

  final String? devoteeId;
  final String? slotId;
  final DateTime? assignmentDate;
  final String? status;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (devoteeId != null) 'devoteeId': devoteeId,
        if (slotId != null) 'slotId': slotId,
        if (assignmentDate != null)
          'assignmentDate': AppDateTimeUtils.formatDateForApi(assignmentDate!),
        if (status != null) 'status': status,
      };
}

/// Matches `SevaSlotUpdateRequest` in `openapi.yaml` (v0.2.0).
class SevaSlotUpdateRequestDto {
  const SevaSlotUpdateRequestDto({
    this.capacity,
    this.active,
  });

  final int? capacity;
  final bool? active;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (capacity != null) 'capacity': capacity,
        if (active != null) 'active': active,
      };
}

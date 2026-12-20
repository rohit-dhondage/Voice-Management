import '../../../core/utils/date_time_utils.dart';

/// Request DTO matching `SevaRequestCreate` in `openapi.yaml` (v0.2.0).
class SevaRequestCreateDto {
  const SevaRequestCreateDto({
    required this.sevaId,
    required this.slotId,
    required this.requestedDate,
    this.remarks,
  });

  final String sevaId;
  final String slotId;
  final DateTime requestedDate;
  final String? remarks;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'sevaId': sevaId,
        'slotId': slotId,
        'requestedDate': AppDateTimeUtils.formatDateForApi(requestedDate),
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

/// Request DTO matching `SevaRequestUpdate` in `openapi.yaml` (v0.2.0).
class SevaRequestUpdateDto {
  const SevaRequestUpdateDto({
    this.sevaId,
    this.slotId,
    this.requestedDate,
    this.remarks,
  });

  final String? sevaId;
  final String? slotId;
  final DateTime? requestedDate;
  final String? remarks;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (sevaId != null) 'sevaId': sevaId,
        if (slotId != null) 'slotId': slotId,
        if (requestedDate != null)
          'requestedDate': AppDateTimeUtils.formatDateForApi(requestedDate!),
        if (remarks != null) 'remarks': remarks,
      };
}

/// Request DTO matching `SevaAssignmentChangeRequestCreate`.
class SevaAssignmentChangeRequestCreateDto {
  const SevaAssignmentChangeRequestCreateDto({
    this.requestedSlotId,
    this.requestedDate,
    required this.reason,
  });

  final String? requestedSlotId;
  final DateTime? requestedDate;
  final String reason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (requestedSlotId != null) 'requestedSlotId': requestedSlotId,
        if (requestedDate != null)
          'requestedDate': AppDateTimeUtils.formatDateForApi(requestedDate!),
        'reason': reason,
      };
}

/// Request DTO matching `SevaCompletionReportRequest`.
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

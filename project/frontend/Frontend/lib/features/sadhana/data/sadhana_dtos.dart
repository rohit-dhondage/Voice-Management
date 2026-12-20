import '../../../core/utils/date_time_utils.dart';
import '../domain/sadhana_models.dart';

/// Input DTO matching `SadhanaActivityInput` in `openapi.yaml` (v0.2.0).
///
/// Clients submit raw activity values ONLY — never scores.
class SadhanaActivityInputDto {
  const SadhanaActivityInputDto({
    required this.activityId,
    required this.value,
  });

  final String activityId;
  final Object value;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'activityId': activityId,
        'value': value,
      };
}

/// Request DTO matching `SadhanaEntryCreateRequest` in `openapi.yaml` (v0.2.0).
class SadhanaEntryCreateRequestDto {
  const SadhanaEntryCreateRequestDto({
    required this.entryDate,
    required this.activities,
    this.remarks,
  });

  final DateTime entryDate;
  final List<SadhanaActivityInputDto> activities;
  final String? remarks;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'entryDate': AppDateTimeUtils.formatDateForApi(entryDate),
        'activities': activities.map((a) => a.toJson()).toList(growable: false),
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

/// Request DTO matching `SadhanaEntryCorrectRequest` in `openapi.yaml` (v0.2.0).
class SadhanaEntryCorrectRequestDto {
  const SadhanaEntryCorrectRequestDto({
    required this.activities,
    this.remarks,
    this.correctionReason,
  });

  final List<SadhanaActivityInputDto> activities;
  final String? remarks;
  final String? correctionReason;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'activities': activities.map((a) => a.toJson()).toList(growable: false),
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
        if (correctionReason != null && correctionReason!.isNotEmpty)
          'correctionReason': correctionReason,
      };
}

/// Response DTO matching `SadhanaActivityDefinition` in `openapi.yaml` (v0.2.0).
class SadhanaActivityDefinitionDto {
  const SadhanaActivityDefinitionDto({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.valueType,
    required this.unit,
    this.allowedValues,
    this.minValue,
    this.maxValue,
  });

  final String id;
  final String code;
  final String name;
  final String category;
  final String valueType;
  final String unit;
  final List<String>? allowedValues;
  final num? minValue;
  final num? maxValue;

  factory SadhanaActivityDefinitionDto.fromJson(Map<String, dynamic> json) {
    final rawAllowed = json['allowedValues'];
    return SadhanaActivityDefinitionDto(
      id: json['id'] as String,
      code: json['code'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      valueType: json['valueType'] as String,
      unit: json['unit'] as String,
      allowedValues: rawAllowed is List
          ? rawAllowed.whereType<String>().toList(growable: false)
          : null,
      minValue: json['minValue'] as num?,
      maxValue: json['maxValue'] as num?,
    );
  }

  SadhanaActivityDefinition toDomain() => SadhanaActivityDefinition(
        id: id,
        code: code,
        name: name,
        category: SadhanaCategory.fromApi(category),
        valueType: SadhanaValueType.fromApi(valueType),
        unit: SadhanaUnit.fromApi(unit),
        allowedValues: allowedValues,
        minValue: minValue,
        maxValue: maxValue,
      );
}

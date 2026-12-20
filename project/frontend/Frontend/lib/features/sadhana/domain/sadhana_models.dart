import '../../../core/network/app_failure.dart';

/// Exact category enum from `SadhanaActivityDefinition.category` (`openapi.yaml v0.2.0`).
enum SadhanaCategory {
  body('BODY', 'Body'),
  soul('SOUL', 'Soul'),
  studiesAndCleanliness('STUDIES_AND_CLEANLINESS', 'Studies & Cleanliness');

  const SadhanaCategory(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SadhanaCategory fromApi(String value) {
    return SadhanaCategory.values.firstWhere(
      (c) => c.apiValue == value,
      orElse: () => SadhanaCategory.body,
    );
  }
}

/// Exact value type enum from `SadhanaActivityDefinition.valueType`.
enum SadhanaValueType {
  boolean('BOOLEAN'),
  integer('INTEGER'),
  decimal('DECIMAL'),
  time('TIME'),
  enumValue('ENUM');

  const SadhanaValueType(this.apiValue);

  final String apiValue;

  static SadhanaValueType fromApi(String value) {
    return SadhanaValueType.values.firstWhere(
      (t) => t.apiValue == value,
      orElse: () => SadhanaValueType.boolean,
    );
  }
}

/// Exact unit enum from `SadhanaActivityDefinition.unit`.
enum SadhanaUnit {
  boolean('BOOLEAN', ''),
  rounds('ROUNDS', 'rounds'),
  minutes('MINUTES', 'mins'),
  hours('HOURS', 'hrs'),
  hhMm('HH_MM', 'HH:mm'),
  status('STATUS', ''),
  count('COUNT', 'count');

  const SadhanaUnit(this.apiValue, this.shortLabel);

  final String apiValue;
  final String shortLabel;

  static SadhanaUnit fromApi(String value) {
    return SadhanaUnit.values.firstWhere(
      (u) => u.apiValue == value,
      orElse: () => SadhanaUnit.boolean,
    );
  }
}

class SadhanaActivityDefinition {
  const SadhanaActivityDefinition({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.valueType,
    required this.unit,
    this.allowedValues,
    this.minValue,
    this.maxValue,
    this.helperText,
  });

  final String id;
  final String code;
  final String name;
  final SadhanaCategory category;
  final SadhanaValueType valueType;
  final SadhanaUnit unit;
  final List<String>? allowedValues;
  final num? minValue;
  final num? maxValue;

  /// Optional UI hint (e.g., workbook target or TODO note).
  final String? helperText;
}

class SadhanaActivityValue {
  const SadhanaActivityValue({
    required this.activityId,
    required this.activityName,
    required this.value,
  });

  final String activityId;
  final String activityName;

  /// Raw value: bool, int, double, HH:mm String, or enum String.
  final Object value;
}

class SadhanaEntry {
  const SadhanaEntry({
    required this.id,
    required this.userId,
    required this.entryDate,
    required this.activities,
    required this.calculatedScore,
    required this.locked,
    this.lockedAt,
    this.remarks,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final DateTime entryDate;
  final List<SadhanaActivityValue> activities;

  /// Calculated exclusively by the backend.
  final double calculatedScore;

  final bool locked;
  final DateTime? lockedAt;
  final String? remarks;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class SadhanaWeek {
  const SadhanaWeek({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.locked,
    this.lockedAt,
    required this.weeklyTotalScore,
    required this.entries,
  });

  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final bool locked;
  final DateTime? lockedAt;
  final double weeklyTotalScore;
  final List<SadhanaEntry> entries;

  SadhanaEntry? entryForDate(DateTime date) {
    for (final entry in entries) {
      if (entry.entryDate.year == date.year &&
          entry.entryDate.month == date.month &&
          entry.entryDate.day == date.day) {
        return entry;
      }
    }
    return null;
  }
}

class SadhanaScoreSummary {
  const SadhanaScoreSummary({
    required this.currentWeekScore,
    required this.currentMonthAverage,
  });

  final double currentWeekScore;

  /// Excludes the current incomplete week (Option A per confirmed rules).
  final double currentMonthAverage;
}

class SadhanaAuditItem {
  const SadhanaAuditItem({
    required this.id,
    required this.action,
    required this.actorName,
    this.previousValue,
    this.newValue,
    this.reason,
    required this.timestamp,
  });

  final String id;
  final String action;
  final String actorName;
  final String? previousValue;
  final String? newValue;
  final String? reason;
  final DateTime timestamp;
}

sealed class SadhanaResult<T> {
  const SadhanaResult();
}

final class SadhanaSuccess<T> extends SadhanaResult<T> {
  const SadhanaSuccess(this.value);

  final T value;
}

final class SadhanaError<T> extends SadhanaResult<T> {
  const SadhanaError(this.failure);

  final AppFailure failure;
}

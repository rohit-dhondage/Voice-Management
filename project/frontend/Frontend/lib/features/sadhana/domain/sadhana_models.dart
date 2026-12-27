import '../../../core/network/app_failure.dart';

/// Exact category enum from `SadhanaActivityDefinition.category` (`openapi.yaml v0.4.0`).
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

/// Exact value type enum from `SadhanaActivityDefinition.valueType` (v0.4.0).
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

/// Exact unit enum from `SadhanaActivityDefinition.unit` (`openapi.yaml v0.4.0`).
/// Deprecated `ROUNDS` and `COUNT` units were removed in v0.4.0.
enum SadhanaUnit {
  boolean('BOOLEAN', ''),
  minutes('MINUTES', 'mins'),
  hours('HOURS', 'hrs'),
  hhMm('HH_MM', 'HH:mm'),
  status('STATUS', '');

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

/// Checkpoint scoring slab matching `SadhanaSlab` in `openapi.yaml` (v0.4.0).
class SadhanaSlab {
  const SadhanaSlab({
    this.upToAndIncluding,
    required this.marks,
  });

  /// Checkpoint threshold (`HH:mm` or minutes string); `null` for final slab.
  final String? upToAndIncluding;
  final double marks;
}

/// Per-category summary matching `CategoryScoreSummary` in `openapi.yaml` (v0.4.0).
class CategoryScoreSummary {
  const CategoryScoreSummary({
    required this.category,
    required this.marksObtained,
    required this.maxMarks,
    required this.percentage,
  });

  final SadhanaCategory category;
  final double marksObtained;
  final double maxMarks;
  final double percentage;
}

/// Weekly target progress matching `WeeklyTargetProgress` in `openapi.yaml` (v0.4.0).
class WeeklyTargetProgress {
  const WeeklyTargetProgress({
    required this.activityCode,
    required this.activityName,
    required this.totalSoFar,
    required this.weeklyTarget,
    required this.maxMarks,
    required this.marksSoFar,
  });

  final String activityCode;
  final String activityName;
  final double totalSoFar;
  final double weeklyTarget;
  final double maxMarks;
  final double marksSoFar;
}

/// Personal streaks & consistency stats (`GET /sadhana/me/stats`, `x-proposed: true`).
class SadhanaStats {
  const SadhanaStats({
    required this.currentStreakDays,
    required this.bestStreakDays,
    required this.totalDaysFilled,
    required this.daysFilledInMonth,
    required this.eligibleDaysInMonth,
    required this.monthlyConsistencyPercent,
    this.previousMonthDaysFilled,
    required this.asOfIstDate,
  });

  final int currentStreakDays;
  final int bestStreakDays;
  final int totalDaysFilled;
  final int daysFilledInMonth;
  final int eligibleDaysInMonth;
  final double monthlyConsistencyPercent;
  final int? previousMonthDaysFilled;
  final DateTime asOfIstDate;
}

/// Activity metadata matching `SadhanaActivityDefinition` in `openapi.yaml` (v0.4.0).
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
    required this.weeklyMaxMarks,
    this.weeklyTarget,
    required this.notDoneValue,
    this.slabs,
    required this.configVersion,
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
  final double weeklyMaxMarks;
  final double? weeklyTarget;

  /// Explicit value required when activity was not performed (no partial entries).
  final Object notDoneValue;

  final List<SadhanaSlab>? slabs;
  final String configVersion;

  /// Optional UI hint from server/mock.
  final String? helperText;
}

class SadhanaActivityValue {
  const SadhanaActivityValue({
    required this.activityId,
    required this.activityName,
    required this.value,
    this.marks,
  });

  final String activityId;
  final String activityName;

  /// Raw value: bool, int, double, HH:mm String, or enum String.
  final Object value;

  /// Backend-calculated marks for this activity.
  final double? marks;
}

class SadhanaEntry {
  const SadhanaEntry({
    required this.id,
    required this.userId,
    required this.entryDate,
    required this.activities,
    required this.calculatedScore,
    this.cardFillingMarks = 0,
    this.late = false,
    this.configVersion = '',
    this.categorySummaries = const <CategoryScoreSummary>[],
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

  /// 5 marks if submitted on entryDate or next day before 23:59:59 IST; 0 otherwise.
  final double cardFillingMarks;

  final bool late;
  final String configVersion;
  final List<CategoryScoreSummary> categorySummaries;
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
    this.finalWeeklyPercentage,
    this.configVersion,
    this.categorySummaries = const <CategoryScoreSummary>[],
    this.weeklyTargetProgress = const <WeeklyTargetProgress>[],
    required this.entries,
  });

  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final bool locked;
  final DateTime? lockedAt;
  final double weeklyTotalScore;

  /// Server-calculated `(Body % + Soul % + Studies & Cleanliness %) / 3`.
  final double? finalWeeklyPercentage;

  final String? configVersion;
  final List<CategoryScoreSummary> categorySummaries;
  final List<WeeklyTargetProgress> weeklyTargetProgress;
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

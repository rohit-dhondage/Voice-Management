import '../../../core/utils/date_time_utils.dart';
import '../domain/sadhana_models.dart';

/// Input DTO matching `SadhanaActivityInput` in `openapi.yaml` (v0.4.0).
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

/// Request DTO matching `SadhanaEntryCreateRequest` in `openapi.yaml` (v0.4.0).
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

/// Request DTO matching `SadhanaEntryCorrectRequest` in `openapi.yaml` (v0.4.0).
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

/// Response DTO matching `SadhanaSlab` in `openapi.yaml` (v0.4.0).
class SadhanaSlabDto {
  const SadhanaSlabDto({
    this.upToAndIncluding,
    required this.marks,
  });

  final String? upToAndIncluding;
  final double marks;

  factory SadhanaSlabDto.fromJson(Map<String, dynamic> json) => SadhanaSlabDto(
        upToAndIncluding: json['upToAndIncluding'] as String?,
        marks: (json['marks'] as num).toDouble(),
      );

  SadhanaSlab toDomain() => SadhanaSlab(
        upToAndIncluding: upToAndIncluding,
        marks: marks,
      );
}

/// Response DTO matching `CategoryScoreSummary` in `openapi.yaml` (v0.4.0).
class CategoryScoreSummaryDto {
  const CategoryScoreSummaryDto({
    required this.category,
    required this.marksObtained,
    required this.maxMarks,
    required this.percentage,
  });

  final String category;
  final double marksObtained;
  final double maxMarks;
  final double percentage;

  factory CategoryScoreSummaryDto.fromJson(Map<String, dynamic> json) =>
      CategoryScoreSummaryDto(
        category: json['category'] as String,
        // Live Render backend currently sends `earnedMarks` instead of contract `marksObtained`.
        marksObtained:
            ((json['marksObtained'] ?? json['earnedMarks'] ?? 0) as num)
                .toDouble(),
        maxMarks: ((json['maxMarks'] ?? 0) as num).toDouble(),
        percentage: ((json['percentage'] ?? 0) as num).toDouble(),
      );

  CategoryScoreSummary toDomain() => CategoryScoreSummary(
        category: SadhanaCategory.fromApi(category),
        marksObtained: marksObtained,
        maxMarks: maxMarks,
        percentage: percentage,
      );
}

/// Response DTO matching `WeeklyTargetProgress` in `openapi.yaml` (v0.4.0).
class WeeklyTargetProgressDto {
  const WeeklyTargetProgressDto({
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

  factory WeeklyTargetProgressDto.fromJson(Map<String, dynamic> json) =>
      WeeklyTargetProgressDto(
        activityCode: json['activityCode'] as String,
        activityName: json['activityName'] as String,
        // Live Render backend currently sends `actualValue`/`targetValue`/`earnedMarks`
        // instead of contract `totalSoFar`/`weeklyTarget`/`marksSoFar`.
        totalSoFar:
            ((json['totalSoFar'] ?? json['actualValue'] ?? 0) as num)
                .toDouble(),
        weeklyTarget:
            ((json['weeklyTarget'] ?? json['targetValue'] ?? 0) as num)
                .toDouble(),
        maxMarks: ((json['maxMarks'] ?? 0) as num).toDouble(),
        marksSoFar:
            ((json['marksSoFar'] ?? json['earnedMarks'] ?? 0) as num)
                .toDouble(),
      );

  WeeklyTargetProgress toDomain() => WeeklyTargetProgress(
        activityCode: activityCode,
        activityName: activityName,
        totalSoFar: totalSoFar,
        weeklyTarget: weeklyTarget,
        maxMarks: maxMarks,
        marksSoFar: marksSoFar,
      );
}

/// Response DTO matching `SadhanaActivityDefinition` in `openapi.yaml` (v0.4.0).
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
    required this.weeklyMaxMarks,
    this.weeklyTarget,
    required this.notDoneValue,
    this.slabs,
    required this.configVersion,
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
  final double weeklyMaxMarks;
  final double? weeklyTarget;
  final Object notDoneValue;
  final List<SadhanaSlabDto>? slabs;
  final String configVersion;

  factory SadhanaActivityDefinitionDto.fromJson(Map<String, dynamic> json) {
    final rawAllowed = json['allowedValues'];
    final rawSlabs = json['slabs'];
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
      weeklyMaxMarks: (json['weeklyMaxMarks'] as num).toDouble(),
      weeklyTarget: (json['weeklyTarget'] as num?)?.toDouble(),
      notDoneValue: json['notDoneValue'] as Object,
      slabs: rawSlabs is List
          ? rawSlabs
              .whereType<Map<String, dynamic>>()
              .map(SadhanaSlabDto.fromJson)
              .toList(growable: false)
          : null,
      configVersion: json['configVersion'] as String,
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
        weeklyMaxMarks: weeklyMaxMarks,
        weeklyTarget: weeklyTarget,
        notDoneValue: notDoneValue,
        slabs: slabs?.map((s) => s.toDomain()).toList(growable: false),
        configVersion: configVersion,
      );
}

/// Response DTO matching `SadhanaEntryData` in `openapi.yaml` (v0.4.0).
class SadhanaEntryDto {
  const SadhanaEntryDto({
    required this.id,
    required this.userId,
    required this.entryDate,
    required this.activities,
    required this.calculatedScore,
    required this.cardFillingMarks,
    required this.late,
    required this.configVersion,
    this.categorySummaries = const <CategoryScoreSummaryDto>[],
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
  final double calculatedScore;
  final double cardFillingMarks;
  final bool late;
  final String configVersion;
  final List<CategoryScoreSummaryDto> categorySummaries;
  final bool locked;
  final DateTime? lockedAt;
  final String? remarks;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory SadhanaEntryDto.fromJson(Map<String, dynamic> json) {
    final rawActivities =
        json['activities'] as List<dynamic>? ?? const <dynamic>[];
    final rawCats =
        json['categorySummaries'] as List<dynamic>? ?? const <dynamic>[];
    final rawLockedAt = json['lockedAt'] as String?;

    return SadhanaEntryDto(
      id: json['id'] as String,
      userId: json['userId'] as String,
      entryDate: AppDateTimeUtils.parseApiDate(json['entryDate'] as String),
      activities: rawActivities
          .whereType<Map<String, dynamic>>()
          .map(
            (a) => SadhanaActivityValue(
              activityId: a['activityId'] as String,
              activityName: a['activityName'] as String,
              value: a['value'] as Object,
              marks: (a['marks'] as num?)?.toDouble(),
            ),
          )
          .toList(growable: false),
      calculatedScore: (json['calculatedScore'] as num).toDouble(),
      cardFillingMarks: (json['cardFillingMarks'] as num? ?? 0).toDouble(),
      late: json['late'] as bool? ?? false,
      configVersion: json['configVersion'] as String? ?? '',
      categorySummaries: rawCats
          .whereType<Map<String, dynamic>>()
          .map(CategoryScoreSummaryDto.fromJson)
          .toList(growable: false),
      locked: json['locked'] as bool? ?? false,
      lockedAt: rawLockedAt != null
          ? AppDateTimeUtils.parseUtcTimestamp(rawLockedAt)
          : null,
      remarks: json['remarks'] as String?,
      createdAt: AppDateTimeUtils.parseUtcTimestamp(
        json['createdAt'] as String,
      ),
      updatedAt: AppDateTimeUtils.parseUtcTimestamp(
        json['updatedAt'] as String,
      ),
    );
  }

  SadhanaEntry toDomain() => SadhanaEntry(
        id: id,
        userId: userId,
        entryDate: entryDate,
        activities: activities,
        calculatedScore: calculatedScore,
        cardFillingMarks: cardFillingMarks,
        late: late,
        configVersion: configVersion,
        categorySummaries:
            categorySummaries.map((c) => c.toDomain()).toList(growable: false),
        locked: locked,
        lockedAt: lockedAt,
        remarks: remarks,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
}

/// Response DTO matching `SadhanaWeekData` in `openapi.yaml` (v0.4.0).
class SadhanaWeekDto {
  const SadhanaWeekDto({
    required this.weekStartDate,
    required this.weekEndDate,
    required this.locked,
    this.lockedAt,
    required this.weeklyTotalScore,
    this.finalWeeklyPercentage,
    this.configVersion,
    this.categorySummaries = const <CategoryScoreSummaryDto>[],
    this.weeklyTargetProgress = const <WeeklyTargetProgressDto>[],
    required this.entries,
  });

  final DateTime weekStartDate;
  final DateTime weekEndDate;
  final bool locked;
  final DateTime? lockedAt;
  final double weeklyTotalScore;
  final double? finalWeeklyPercentage;
  final String? configVersion;
  final List<CategoryScoreSummaryDto> categorySummaries;
  final List<WeeklyTargetProgressDto> weeklyTargetProgress;
  final List<SadhanaEntryDto> entries;

  factory SadhanaWeekDto.fromJson(Map<String, dynamic> json) {
    final rawLockedAt = json['lockedAt'] as String?;
    final rawCats =
        json['categorySummaries'] as List<dynamic>? ?? const <dynamic>[];
    final rawTargets =
        json['weeklyTargetProgress'] as List<dynamic>? ?? const <dynamic>[];
    final rawEntries = json['entries'] as List<dynamic>? ?? const <dynamic>[];

    return SadhanaWeekDto(
      weekStartDate:
          AppDateTimeUtils.parseApiDate(json['weekStartDate'] as String),
      weekEndDate: AppDateTimeUtils.parseApiDate(json['weekEndDate'] as String),
      locked: json['locked'] as bool? ?? false,
      lockedAt: rawLockedAt != null
          ? AppDateTimeUtils.parseUtcTimestamp(rawLockedAt)
          : null,
      weeklyTotalScore: (json['weeklyTotalScore'] as num? ?? 0).toDouble(),
      finalWeeklyPercentage:
          (json['finalWeeklyPercentage'] as num?)?.toDouble(),
      configVersion: json['configVersion'] as String?,
      categorySummaries: rawCats
          .whereType<Map<String, dynamic>>()
          .map(CategoryScoreSummaryDto.fromJson)
          .toList(growable: false),
      weeklyTargetProgress: rawTargets
          .whereType<Map<String, dynamic>>()
          .map(WeeklyTargetProgressDto.fromJson)
          .toList(growable: false),
      entries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(SadhanaEntryDto.fromJson)
          .toList(growable: false),
    );
  }

  SadhanaWeek toDomain() => SadhanaWeek(
        weekStartDate: weekStartDate,
        weekEndDate: weekEndDate,
        locked: locked,
        lockedAt: lockedAt,
        weeklyTotalScore: weeklyTotalScore,
        finalWeeklyPercentage: finalWeeklyPercentage,
        configVersion: configVersion,
        categorySummaries:
            categorySummaries.map((c) => c.toDomain()).toList(growable: false),
        weeklyTargetProgress: weeklyTargetProgress
            .map((t) => t.toDomain())
            .toList(growable: false),
        entries: entries.map((e) => e.toDomain()).toList(growable: false),
      );
}

/// Response DTO matching `SadhanaStatsData` (`x-proposed: true`).
class SadhanaStatsDto {
  const SadhanaStatsDto({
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

  factory SadhanaStatsDto.fromJson(Map<String, dynamic> json) =>
      SadhanaStatsDto(
        currentStreakDays: json['currentStreakDays'] as int,
        bestStreakDays: json['bestStreakDays'] as int,
        totalDaysFilled: json['totalDaysFilled'] as int,
        daysFilledInMonth: json['daysFilledInMonth'] as int,
        eligibleDaysInMonth: json['eligibleDaysInMonth'] as int,
        monthlyConsistencyPercent:
            (json['monthlyConsistencyPercent'] as num).toDouble(),
        previousMonthDaysFilled: json['previousMonthDaysFilled'] as int?,
        asOfIstDate:
            AppDateTimeUtils.parseApiDate(json['asOfIstDate'] as String),
      );

  SadhanaStats toDomain() => SadhanaStats(
        currentStreakDays: currentStreakDays,
        bestStreakDays: bestStreakDays,
        totalDaysFilled: totalDaysFilled,
        daysFilledInMonth: daysFilledInMonth,
        eligibleDaysInMonth: eligibleDaysInMonth,
        monthlyConsistencyPercent: monthlyConsistencyPercent,
        previousMonthDaysFilled: previousMonthDaysFilled,
        asOfIstDate: asOfIstDate,
      );
}

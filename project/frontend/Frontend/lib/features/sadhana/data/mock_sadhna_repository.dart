import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/sadhana_models.dart';
import 'sadhana_dtos.dart';
import 'sadhana_repository.dart';

/// Deterministic mock implementation of [SadhanaRepository] seeded with the
/// exact activity definitions from `openapi.yaml` v0.2.0 and the Sadhana Card
/// workbook templates.
///
/// Server-authoritative simulation: scores are calculated ONLY inside this
/// mock backend and never sent by client DTOs.
class MockSadhanaRepository implements SadhanaRepository {
  MockSadhanaRepository({
    this.simulatedDelay = const Duration(milliseconds: 350),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seedInitialEntries();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const String _mockUserId = '00000000-0000-4000-8000-000000000001';

  final Map<String, SadhanaEntry> _entriesByDateKey = <String, SadhanaEntry>{};
  final Map<String, List<SadhanaAuditItem>> _auditByEntryId =
      <String, List<SadhanaAuditItem>>{};
  int _nextEntrySeq = 100;

  static const List<SadhanaActivityDefinition> activities =
      <SadhanaActivityDefinition>[
    // BODY
    SadhanaActivityDefinition(
      id: 'act-wake-up',
      code: 'WAKE_UP_TIME',
      name: 'Wake Up Time',
      category: SadhanaCategory.body,
      valueType: SadhanaValueType.time,
      unit: SadhanaUnit.hhMm,
      helperText: '24-hour time picked via clock',
    ),
    SadhanaActivityDefinition(
      id: 'act-day-rest',
      code: 'DAY_REST_MINUTES',
      name: 'Day Rest',
      category: SadhanaCategory.body,
      valueType: SadhanaValueType.integer,
      unit: SadhanaUnit.minutes,
      minValue: 0,
      maxValue: 480,
      helperText: 'Minutes slept during the day',
    ),
    SadhanaActivityDefinition(
      id: 'act-to-bed',
      code: 'TO_BED_TIME',
      name: 'To Bed Time',
      category: SadhanaCategory.body,
      valueType: SadhanaValueType.time,
      unit: SadhanaUnit.hhMm,
    ),
    // SOUL
    SadhanaActivityDefinition(
      id: 'act-japa',
      code: 'JAPA_COMPLETION_TIME',
      name: 'Japa Completion Time',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.time,
      unit: SadhanaUnit.hhMm,
    ),
    SadhanaActivityDefinition(
      id: 'act-reading',
      code: 'SP_BOOK_READING_MINUTES',
      name: 'SP Book Reading',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.integer,
      unit: SadhanaUnit.minutes,
      minValue: 0,
      maxValue: 600,
      helperText: 'Daily minutes read (weekly group target scored by server)',
    ),
    SadhanaActivityDefinition(
      id: 'act-hearing',
      code: 'PRESCRIBED_HEARING_MINUTES',
      name: 'Prescribed Lecture Hearing',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.integer,
      unit: SadhanaUnit.minutes,
      minValue: 0,
      maxValue: 600,
    ),
    SadhanaActivityDefinition(
      id: 'act-common-class',
      code: 'COMMON_COUNSELLOR_CLASS',
      name: 'Common Hearing / Counsellor Class',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.boolean,
      unit: SadhanaUnit.boolean,
      helperText: 'Once a week',
    ),
    SadhanaActivityDefinition(
      id: 'act-mangal-arti',
      code: 'MANGAL_ARTI_NA_TA',
      name: 'Mangal Arti + NA + TA',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.enumValue,
      unit: SadhanaUnit.status,
      allowedValues: <String>['ON_TIME', 'LATE', 'ABSENT'],
    ),
    SadhanaActivityDefinition(
      id: 'act-morning-class',
      code: 'MORNING_CLASS',
      name: 'Morning Class',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.enumValue,
      unit: SadhanaUnit.status,
      allowedValues: <String>['ON_TIME', 'LATE', 'ABSENT'],
    ),
    SadhanaActivityDefinition(
      id: 'act-shikshashtakam',
      code: 'SHIKSHASHTAKAM_REPORTING',
      name: 'Shikshashtakam Reporting',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.enumValue,
      unit: SadhanaUnit.status,
      allowedValues: <String>['ON_TIME', 'LATE', 'ABSENT'],
    ),
    // STUDIES & CLEANLINESS
    SadhanaActivityDefinition(
      id: 'act-study',
      code: 'STUDY_HOURS',
      name: 'Study / Working Hours',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.decimal,
      unit: SadhanaUnit.hours,
      minValue: 0,
      maxValue: 18,
      helperText: 'Common 5-hour target per SRS 9.8 (tracked separately)',
    ),
    SadhanaActivityDefinition(
      id: 'act-bunks',
      code: 'COLLEGE_CLASS_BUNKS',
      name: 'College Class Bunks',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.integer,
      unit: SadhanaUnit.count,
      minValue: 0,
      maxValue: 10,
    ),
    SadhanaActivityDefinition(
      id: 'act-sleeps',
      code: 'COLLEGE_CLASS_SLEEPS',
      name: 'College Class Sleeps',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.integer,
      unit: SadhanaUnit.count,
      minValue: 0,
      maxValue: 10,
    ),
    SadhanaActivityDefinition(
      id: 'act-cleanliness',
      code: 'CLEANLINESS',
      name: 'Cleanliness',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.boolean,
      unit: SadhanaUnit.boolean,
      helperText: 'Fresh dhoti-kurta in MP; bath if slept > 1 hr',
    ),
    SadhanaActivityDefinition(
      id: 'act-cleaning-area',
      code: 'CLEANING_ALLOTTED_AREA',
      name: 'Cleaning Allotted Area',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.boolean,
      unit: SadhanaUnit.boolean,
    ),
    SadhanaActivityDefinition(
      id: 'act-skill-learning',
      code: 'SKILL_LEARNING',
      name: 'Skill Learning',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.boolean,
      unit: SadhanaUnit.boolean,
      helperText: 'TODO: Confirm boolean vs hours with workbook',
    ),
  ];

  void _seedInitialEntries() {
    final todayIst = AppDateTimeUtils.todayIstDate();
    final currentWeekStart = AppDateTimeUtils.weekStartMonday(todayIst);

    // Seed 2 recent entries in current open week.
    _addMockEntry(
      date: currentWeekStart,
      score: 112,
      locked: false,
      remarks: 'Good morning sadhana.',
    );
    if (todayIst.isAfter(currentWeekStart)) {
      _addMockEntry(
        date: currentWeekStart.add(const Duration(days: 1)),
        score: 98,
        locked: false,
      );
    }

    // Seed locked entries in the previous 3 weeks for history & pagination testing.
    for (var weeksAgo = 1; weeksAgo <= 3; weeksAgo++) {
      final start = currentWeekStart.subtract(Duration(days: 7 * weeksAgo));
      for (var day = 0; day < 7; day++) {
        if (weeksAgo == 2 && day == 5) continue; // leave one missing day
        _addMockEntry(
          date: start.add(Duration(days: day)),
          score: (90 + (day * 4) - (weeksAgo * 3)).toDouble(),
          locked: true,
        );
      }
    }
  }

  void _addMockEntry({
    required DateTime date,
    required double score,
    required bool locked,
    String? remarks,
  }) {
    final key = AppDateTimeUtils.formatDateForApi(date);
    final id = 'entry-${_nextEntrySeq++}';
    final createdUtc = AppDateTimeUtils.istComponentsToUtc(
      year: date.year,
      month: date.month,
      day: date.day,
      hour: 21,
      minute: 15,
    );
    final lockUtc =
        locked ? AppDateTimeUtils.sadhanaLockDeadlineUtc(date) : null;

    final values = <SadhanaActivityValue>[
      const SadhanaActivityValue(
        activityId: 'act-wake-up',
        activityName: 'Wake Up Time',
        value: '04:00',
      ),
      const SadhanaActivityValue(
        activityId: 'act-day-rest',
        activityName: 'Day Rest',
        value: 45,
      ),
      const SadhanaActivityValue(
        activityId: 'act-to-bed',
        activityName: 'To Bed Time',
        value: '21:40',
      ),
      const SadhanaActivityValue(
        activityId: 'act-japa',
        activityName: 'Japa Completion Time',
        value: '06:20',
      ),
      const SadhanaActivityValue(
        activityId: 'act-reading',
        activityName: 'SP Book Reading',
        value: 45,
      ),
      const SadhanaActivityValue(
        activityId: 'act-hearing',
        activityName: 'Prescribed Lecture Hearing',
        value: 30,
      ),
      const SadhanaActivityValue(
        activityId: 'act-common-class',
        activityName: 'Common Hearing / Counsellor Class',
        value: false,
      ),
      const SadhanaActivityValue(
        activityId: 'act-mangal-arti',
        activityName: 'Mangal Arti + NA + TA',
        value: 'ON_TIME',
      ),
      const SadhanaActivityValue(
        activityId: 'act-morning-class',
        activityName: 'Morning Class',
        value: 'ON_TIME',
      ),
      const SadhanaActivityValue(
        activityId: 'act-shikshashtakam',
        activityName: 'Shikshashtakam Reporting',
        value: 'ON_TIME',
      ),
      const SadhanaActivityValue(
        activityId: 'act-study',
        activityName: 'Study / Working Hours',
        value: 5.0,
      ),
      const SadhanaActivityValue(
        activityId: 'act-bunks',
        activityName: 'College Class Bunks',
        value: 0,
      ),
      const SadhanaActivityValue(
        activityId: 'act-sleeps',
        activityName: 'College Class Sleeps',
        value: 0,
      ),
      const SadhanaActivityValue(
        activityId: 'act-cleanliness',
        activityName: 'Cleanliness',
        value: true,
      ),
      const SadhanaActivityValue(
        activityId: 'act-cleaning-area',
        activityName: 'Cleaning Allotted Area',
        value: true,
      ),
      const SadhanaActivityValue(
        activityId: 'act-skill-learning',
        activityName: 'Skill Learning',
        value: false,
      ),
    ];

    _entriesByDateKey[key] = SadhanaEntry(
      id: id,
      userId: _mockUserId,
      entryDate: date,
      activities: values,
      calculatedScore: score,
      locked: locked,
      lockedAt: lockUtc,
      remarks: remarks,
      createdAt: createdUtc,
      updatedAt: createdUtc,
    );

    _auditByEntryId[id] = <SadhanaAuditItem>[
      SadhanaAuditItem(
        id: 'aud-$id-1',
        action: 'CREATED',
        actorName: 'Mock Devotee',
        newValue: 'Initial daily entry submitted',
        timestamp: createdUtc,
      ),
    ];
  }

  /// Mock server-side score calculation (strictly internal to mock backend).
  double _mockCalculateScore(List<SadhanaActivityInputDto> inputs) {
    var score = 5.0; // card-filling marks simulated on time
    for (final input in inputs) {
      final val = input.value;
      if (val is bool && val) score += 5;
      if (val is String && val == 'ON_TIME') score += 5;
      if (val is String && val == 'LATE') score += 2;
      if (val is num && val > 0) score += 8;
    }
    return score.clamp(0, 145).toDouble();
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<SadhanaResult<List<SadhanaActivityDefinition>>> fetchActivities() async {
    await _delay();
    return const SadhanaSuccess<List<SadhanaActivityDefinition>>(activities);
  }

  @override
  Future<SadhanaResult<SadhanaWeek>> fetchCurrentWeek() async {
    final todayIst = AppDateTimeUtils.todayIstDate();
    return fetchWeek(AppDateTimeUtils.weekStartMonday(todayIst));
  }

  @override
  Future<SadhanaResult<SadhanaWeek>> fetchWeek(DateTime weekStartDate) async {
    await _delay();
    final start = AppDateTimeUtils.weekStartMonday(weekStartDate);
    final end = start.add(const Duration(days: 6));
    final nowUtc = _clock().toUtc();
    final locked = AppDateTimeUtils.isPastSadhanaLock(nowUtc, start);
    final lockUtc = locked ? AppDateTimeUtils.sadhanaLockDeadlineUtc(start) : null;

    final weekEntries = <SadhanaEntry>[];
    var total = 0.0;
    for (var i = 0; i < 7; i++) {
      final day = start.add(Duration(days: i));
      final key = AppDateTimeUtils.formatDateForApi(day);
      final entry = _entriesByDateKey[key];
      if (entry != null) {
        final effective = entry.locked == locked
            ? entry
            : SadhanaEntry(
                id: entry.id,
                userId: entry.userId,
                entryDate: entry.entryDate,
                activities: entry.activities,
                calculatedScore: entry.calculatedScore,
                locked: locked,
                lockedAt: lockUtc,
                remarks: entry.remarks,
                createdAt: entry.createdAt,
                updatedAt: entry.updatedAt,
              );
        weekEntries.add(effective);
        total += effective.calculatedScore;
      }
    }

    return SadhanaSuccess<SadhanaWeek>(
      SadhanaWeek(
        weekStartDate: start,
        weekEndDate: end,
        locked: locked,
        lockedAt: lockUtc,
        weeklyTotalScore: total,
        entries: weekEntries,
      ),
    );
  }

  @override
  Future<SadhanaResult<SadhanaEntry>> createEntry(
    SadhanaEntryCreateRequestDto request,
  ) async {
    await _delay();
    final key = AppDateTimeUtils.formatDateForApi(request.entryDate);
    if (_entriesByDateKey.containsKey(key)) {
      return SadhanaError<SadhanaEntry>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'An entry already exists for this date. Edit it instead.',
            code: 'DUPLICATE_ENTRY',
          ),
        ),
      );
    }

    final nowUtc = _clock().toUtc();
    final isLocked =
        AppDateTimeUtils.isPastSadhanaLock(nowUtc, request.entryDate);
    final nameById = <String, String>{
      for (final a in activities) a.id: a.name,
    };

    final id = 'entry-${_nextEntrySeq++}';
    final entry = SadhanaEntry(
      id: id,
      userId: _mockUserId,
      entryDate: DateTime(
        request.entryDate.year,
        request.entryDate.month,
        request.entryDate.day,
      ),
      activities: request.activities
          .map(
            (a) => SadhanaActivityValue(
              activityId: a.activityId,
              activityName: nameById[a.activityId] ?? a.activityId,
              value: a.value,
            ),
          )
          .toList(growable: false),
      calculatedScore: _mockCalculateScore(request.activities),
      locked: isLocked,
      lockedAt: isLocked
          ? AppDateTimeUtils.sadhanaLockDeadlineUtc(request.entryDate)
          : null,
      remarks: request.remarks,
      createdAt: nowUtc,
      updatedAt: nowUtc,
    );

    _entriesByDateKey[key] = entry;
    _auditByEntryId[id] = <SadhanaAuditItem>[
      SadhanaAuditItem(
        id: 'aud-$id-1',
        action: 'CREATED',
        actorName: 'Mock Devotee',
        newValue: isLocked
            ? 'Late historical entry recorded (0 card-filling marks)'
            : 'Daily entry submitted',
        timestamp: nowUtc,
      ),
    ];

    return SadhanaSuccess<SadhanaEntry>(entry);
  }

  @override
  Future<SadhanaResult<SadhanaEntry>> correctEntry(
    String entryId,
    SadhanaEntryCorrectRequestDto request,
  ) async {
    await _delay();
    String? foundKey;
    SadhanaEntry? existing;
    for (final kv in _entriesByDateKey.entries) {
      if (kv.value.id == entryId) {
        foundKey = kv.key;
        existing = kv.value;
        break;
      }
    }

    if (existing == null || foundKey == null) {
      return SadhanaError<SadhanaEntry>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Sadhana entry not found.',
            code: 'RESOURCE_NOT_FOUND',
          ),
        ),
      );
    }

    final nowUtc = _clock().toUtc();
    if (existing.locked ||
        AppDateTimeUtils.isPastSadhanaLock(nowUtc, existing.entryDate)) {
      return SadhanaError<SadhanaEntry>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail:
                'This week is permanently locked after Monday 11:59 PM IST and cannot be edited.',
            code: 'WEEK_LOCKED',
          ),
        ),
      );
    }

    final nameById = <String, String>{
      for (final a in activities) a.id: a.name,
    };

    final updated = SadhanaEntry(
      id: existing.id,
      userId: existing.userId,
      entryDate: existing.entryDate,
      activities: request.activities
          .map(
            (a) => SadhanaActivityValue(
              activityId: a.activityId,
              activityName: nameById[a.activityId] ?? a.activityId,
              value: a.value,
            ),
          )
          .toList(growable: false),
      calculatedScore: _mockCalculateScore(request.activities),
      locked: false,
      remarks: request.remarks ?? existing.remarks,
      createdAt: existing.createdAt, // preserve original submission timestamp
      updatedAt: nowUtc,
    );

    _entriesByDateKey[foundKey] = updated;
    final audit = _auditByEntryId.putIfAbsent(
      entryId,
      () => <SadhanaAuditItem>[],
    );
    audit.add(
      SadhanaAuditItem(
        id: 'aud-$entryId-${audit.length + 1}',
        action: 'CORRECTED',
        actorName: 'Mock Devotee',
        previousValue: 'Score ${existing.calculatedScore.toStringAsFixed(0)}',
        newValue: 'Score ${updated.calculatedScore.toStringAsFixed(0)}',
        reason: request.correctionReason ?? 'Pre-lock correction',
        timestamp: nowUtc,
      ),
    );

    return SadhanaSuccess<SadhanaEntry>(updated);
  }

  @override
  Future<SadhanaResult<SadhanaHistoryPage>> fetchHistory({
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    final all = _entriesByDateKey.values.where((entry) {
      if (fromDate != null && entry.entryDate.isBefore(fromDate)) return false;
      if (toDate != null && entry.entryDate.isAfter(toDate)) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.entryDate.compareTo(a.entryDate));

    final start = (page * size).clamp(0, all.length);
    final end = (start + size).clamp(0, all.length);
    final slice = all.sublist(start, end);
    final totalPages = all.isEmpty ? 0 : ((all.length - 1) ~/ size) + 1;

    return SadhanaSuccess<SadhanaHistoryPage>(
      SadhanaHistoryPage(
        entries: slice,
        meta: PaginationMeta(
          page: page,
          size: size,
          totalElements: all.length,
          totalPages: totalPages,
        ),
      ),
    );
  }

  @override
  Future<SadhanaResult<SadhanaScoreSummary>> fetchScoreSummary() async {
    await _delay();
    final todayIst = AppDateTimeUtils.todayIstDate();
    final currentWeekStart = AppDateTimeUtils.weekStartMonday(todayIst);

    var weekScore = 0.0;
    for (final entry in _entriesByDateKey.values) {
      if (!entry.entryDate.isBefore(currentWeekStart) &&
          !entry.entryDate.isAfter(currentWeekStart.add(const Duration(days: 6)))) {
        weekScore += entry.calculatedScore;
      }
    }

    // Monthly average excludes current incomplete week (Option A).
    final completedEntries = _entriesByDateKey.values
        .where((e) => e.entryDate.isBefore(currentWeekStart))
        .toList();
    final avg = completedEntries.isEmpty
        ? 0.0
        : completedEntries
                .map((e) => e.calculatedScore)
                .reduce((a, b) => a + b) /
            completedEntries.length;

    return SadhanaSuccess<SadhanaScoreSummary>(
      SadhanaScoreSummary(
        currentWeekScore: weekScore,
        currentMonthAverage: double.parse(avg.toStringAsFixed(1)),
      ),
    );
  }

  @override
  Future<SadhanaResult<List<SadhanaAuditItem>>> fetchEntryAuditHistory(
    String entryId,
  ) async {
    await _delay();
    final items = List<SadhanaAuditItem>.from(
      _auditByEntryId[entryId] ?? const <SadhanaAuditItem>[],
    )..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return SadhanaSuccess<List<SadhanaAuditItem>>(items);
  }
}

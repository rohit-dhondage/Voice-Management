import '../../../core/config/feature_flags.dart';
import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/sadhana_models.dart';
import 'sadhana_dtos.dart';
import 'sadhana_repository.dart';

/// Deterministic mock implementation of [SadhanaRepository] aligned with
/// `openapi.yaml` (v0.4.0) and the 22 Dec 2026 Sadhana Scoring Specification.
///
/// Server-authoritative simulation: scores, percentages, and card-filling marks
/// are calculated ONLY inside this mock backend and never sent by client DTOs.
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
  static const String _configVersion = '2026.12.22-v1';

  final Map<String, SadhanaEntry> _entriesByDateKey = <String, SadhanaEntry>{};
  final Map<String, List<SadhanaAuditItem>> _auditByEntryId =
      <String, List<SadhanaAuditItem>>{};
  int _nextEntrySeq = 100;

  /// v0.4.0 activity list (COLLEGE_CLASS_BUNKS & COLLEGE_CLASS_SLEEPS removed;
  /// SKILL_LEARNING uses MINUTES; deprecated ROUNDS & COUNT units removed).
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
      weeklyMaxMarks: 175,
      notDoneValue: '23:59',
      slabs: <SadhanaSlab>[
        SadhanaSlab(upToAndIncluding: '03:55', marks: 25),
        SadhanaSlab(upToAndIncluding: '04:00', marks: 20),
        SadhanaSlab(upToAndIncluding: '04:05', marks: 15),
        SadhanaSlab(upToAndIncluding: '04:10', marks: 10),
        SadhanaSlab(upToAndIncluding: '04:15', marks: 5),
        SadhanaSlab(upToAndIncluding: '04:20', marks: 0),
        SadhanaSlab(marks: -5),
      ],
      configVersion: _configVersion,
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
      weeklyMaxMarks: 175,
      notDoneValue: 0,
      slabs: <SadhanaSlab>[
        SadhanaSlab(upToAndIncluding: '30', marks: 25),
        SadhanaSlab(upToAndIncluding: '60', marks: 20),
        SadhanaSlab(upToAndIncluding: '70', marks: 15),
        SadhanaSlab(upToAndIncluding: '80', marks: 10),
        SadhanaSlab(upToAndIncluding: '90', marks: 5),
        SadhanaSlab(upToAndIncluding: '100', marks: 0),
        SadhanaSlab(marks: -5),
      ],
      configVersion: _configVersion,
      helperText: 'Minutes slept during the day',
    ),
    SadhanaActivityDefinition(
      id: 'act-to-bed',
      code: 'TO_BED_TIME',
      name: 'To Bed Time',
      category: SadhanaCategory.body,
      valueType: SadhanaValueType.time,
      unit: SadhanaUnit.hhMm,
      weeklyMaxMarks: 175,
      notDoneValue: '23:59',
      slabs: <SadhanaSlab>[
        SadhanaSlab(upToAndIncluding: '21:30', marks: 25),
        SadhanaSlab(upToAndIncluding: '21:45', marks: 20),
        SadhanaSlab(upToAndIncluding: '22:00', marks: 15),
        SadhanaSlab(upToAndIncluding: '22:15', marks: 5),
        SadhanaSlab(upToAndIncluding: '22:20', marks: 0),
        SadhanaSlab(marks: -5),
      ],
      configVersion: _configVersion,
    ),
    // SOUL
    SadhanaActivityDefinition(
      id: 'act-japa',
      code: 'JAPA_COMPLETION_TIME',
      name: 'Japa Completion Time',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.time,
      unit: SadhanaUnit.hhMm,
      weeklyMaxMarks: 175,
      notDoneValue: '23:59',
      slabs: <SadhanaSlab>[
        SadhanaSlab(upToAndIncluding: '06:30', marks: 25),
        SadhanaSlab(upToAndIncluding: '10:00', marks: 20),
        SadhanaSlab(upToAndIncluding: '13:00', marks: 15),
        SadhanaSlab(upToAndIncluding: '15:00', marks: 10),
        SadhanaSlab(upToAndIncluding: '18:00', marks: 5),
        SadhanaSlab(upToAndIncluding: '21:00', marks: 0),
        SadhanaSlab(marks: -5),
      ],
      configVersion: _configVersion,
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
      weeklyMaxMarks: 120,
      weeklyTarget: 270,
      notDoneValue: 0,
      configVersion: _configVersion,
      helperText: 'Weekly target scored by server',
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
      weeklyMaxMarks: 30,
      weeklyTarget: 180,
      notDoneValue: 0,
      configVersion: _configVersion,
    ),
    SadhanaActivityDefinition(
      id: 'act-common-class',
      code: 'COMMON_COUNSELLOR_CLASS',
      name: 'Common Hearing / Counsellor Class',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.boolean,
      unit: SadhanaUnit.boolean,
      weeklyMaxMarks: 10,
      notDoneValue: false,
      configVersion: _configVersion,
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
      weeklyMaxMarks: 35,
      notDoneValue: 'ABSENT',
      configVersion: _configVersion,
    ),
    SadhanaActivityDefinition(
      id: 'act-morning-class',
      code: 'MORNING_CLASS',
      name: 'Morning Class',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.enumValue,
      unit: SadhanaUnit.status,
      allowedValues: <String>['ON_TIME', 'LATE', 'ABSENT'],
      weeklyMaxMarks: 35,
      notDoneValue: 'ABSENT',
      configVersion: _configVersion,
    ),
    SadhanaActivityDefinition(
      id: 'act-shikshashtakam',
      code: 'SHIKSHASHTAKAM_REPORTING',
      name: 'Shikshashtakam Reporting',
      category: SadhanaCategory.soul,
      valueType: SadhanaValueType.enumValue,
      unit: SadhanaUnit.status,
      allowedValues: <String>['ON_TIME', 'LATE', 'ABSENT'],
      weeklyMaxMarks: 35,
      notDoneValue: 'ABSENT',
      configVersion: _configVersion,
    ),
    // STUDIES & CLEANLINESS (Yudhishtir omits STUDY_HOURS; max 115 vs 170)
    SadhanaActivityDefinition(
      id: 'act-study',
      code: 'STUDY_HOURS',
      name: 'Study / Working Hours',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.decimal,
      unit: SadhanaUnit.hours,
      minValue: 0,
      maxValue: 18,
      weeklyMaxMarks: 55,
      weeklyTarget: 30,
      notDoneValue: 0.0,
      configVersion: _configVersion,
      helperText: 'Tracked separately from cleanliness',
    ),
    SadhanaActivityDefinition(
      id: 'act-cleanliness',
      code: 'CLEANLINESS',
      name: 'Cleanliness',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.boolean,
      unit: SadhanaUnit.boolean,
      weeklyMaxMarks: 35,
      notDoneValue: false,
      configVersion: _configVersion,
      helperText: 'Fresh dhoti-kurta in MP; bath if slept > 1 hr',
    ),
    SadhanaActivityDefinition(
      id: 'act-cleaning-area',
      code: 'CLEANING_ALLOTTED_AREA',
      name: 'Cleaning Allotted Area',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.boolean,
      unit: SadhanaUnit.boolean,
      weeklyMaxMarks: 35,
      notDoneValue: false,
      configVersion: _configVersion,
    ),
    SadhanaActivityDefinition(
      id: 'act-skill-learning',
      code: 'SKILL_LEARNING',
      name: 'Skill Learning',
      category: SadhanaCategory.studiesAndCleanliness,
      valueType: SadhanaValueType.integer,
      unit: SadhanaUnit.minutes,
      minValue: 0,
      maxValue: 480,
      weeklyMaxMarks: 10,
      weeklyTarget: 600,
      notDoneValue: 0,
      configVersion: _configVersion,
      helperText: 'Minutes practiced today (600 min/week target)',
    ),
  ];

  void _seedInitialEntries() {
    final todayIst = AppDateTimeUtils.todayIstDate();
    final currentWeekStart = AppDateTimeUtils.weekStartMonday(todayIst);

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
        marks: 20,
      ),
      const SadhanaActivityValue(
        activityId: 'act-day-rest',
        activityName: 'Day Rest',
        value: 45,
        marks: 20,
      ),
      const SadhanaActivityValue(
        activityId: 'act-to-bed',
        activityName: 'To Bed Time',
        value: '21:40',
        marks: 20,
      ),
      const SadhanaActivityValue(
        activityId: 'act-japa',
        activityName: 'Japa Completion Time',
        value: '06:20',
        marks: 25,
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
        marks: 5,
      ),
      const SadhanaActivityValue(
        activityId: 'act-morning-class',
        activityName: 'Morning Class',
        value: 'ON_TIME',
        marks: 5,
      ),
      const SadhanaActivityValue(
        activityId: 'act-shikshashtakam',
        activityName: 'Shikshashtakam Reporting',
        value: 'ON_TIME',
        marks: 5,
      ),
      const SadhanaActivityValue(
        activityId: 'act-study',
        activityName: 'Study / Working Hours',
        value: 5.0,
      ),
      const SadhanaActivityValue(
        activityId: 'act-cleanliness',
        activityName: 'Cleanliness',
        value: true,
        marks: 5,
      ),
      const SadhanaActivityValue(
        activityId: 'act-cleaning-area',
        activityName: 'Cleaning Allotted Area',
        value: true,
        marks: 5,
      ),
      const SadhanaActivityValue(
        activityId: 'act-skill-learning',
        activityName: 'Skill Learning',
        value: 30,
      ),
    ];

    _entriesByDateKey[key] = SadhanaEntry(
      id: id,
      userId: _mockUserId,
      entryDate: date,
      activities: values,
      calculatedScore: score,
      cardFillingMarks: 5,
      late: false,
      configVersion: _configVersion,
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

  List<CategoryScoreSummary> _mockCategorySummaries(int entryCount) {
    final factor = entryCount == 0 ? 0.0 : (entryCount / 7.0).clamp(0.0, 1.0);
    final bodyPct = double.parse((82.0 * factor).toStringAsFixed(2));
    final soulPct = double.parse((88.5 * factor).toStringAsFixed(2));
    final studyPct = double.parse((79.0 * factor).toStringAsFixed(2));
    return <CategoryScoreSummary>[
      CategoryScoreSummary(
        category: SadhanaCategory.body,
        marksObtained: double.parse((525 * bodyPct / 100).toStringAsFixed(1)),
        maxMarks: 525,
        percentage: bodyPct,
      ),
      CategoryScoreSummary(
        category: SadhanaCategory.soul,
        marksObtained: double.parse((440 * soulPct / 100).toStringAsFixed(1)),
        maxMarks: 440,
        percentage: soulPct,
      ),
      CategoryScoreSummary(
        category: SadhanaCategory.studiesAndCleanliness,
        marksObtained: double.parse((170 * studyPct / 100).toStringAsFixed(1)),
        maxMarks: 170,
        percentage: studyPct,
      ),
    ];
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<SadhanaResult<List<SadhanaActivityDefinition>>> fetchActivities({
    String? groupId,
  }) async {
    await _delay();
    final lower = (groupId ?? '').toLowerCase();
    final isYudhishtir = lower.contains('yudhishtir');
    final isNakula = lower.contains('nakula');
    final list = <SadhanaActivityDefinition>[];
    for (final act in activities) {
      if (act.code == 'STUDY_HOURS') {
        if (isYudhishtir) continue;
        final target = isNakula ? 13.0 : 30.0;
        list.add(
          SadhanaActivityDefinition(
            id: act.id,
            code: act.code,
            name: act.name,
            category: act.category,
            valueType: act.valueType,
            unit: act.unit,
            allowedValues: act.allowedValues,
            minValue: act.minValue,
            maxValue: act.maxValue,
            weeklyMaxMarks: act.weeklyMaxMarks,
            weeklyTarget: target,
            notDoneValue: act.notDoneValue,
            slabs: act.slabs,
            configVersion: act.configVersion,
            helperText: act.helperText,
          ),
        );
      } else {
        list.add(act);
      }
    }
    return SadhanaSuccess<List<SadhanaActivityDefinition>>(list);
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
    final lockUtc =
        locked ? AppDateTimeUtils.sadhanaLockDeadlineUtc(start) : null;

    final weekEntries = <SadhanaEntry>[];
    var total = 0.0;
    var readingMins = 0.0;
    var hearingMins = 0.0;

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
                cardFillingMarks: entry.cardFillingMarks,
                late: entry.late,
                configVersion: entry.configVersion,
                categorySummaries: entry.categorySummaries,
                locked: locked,
                lockedAt: lockUtc,
                remarks: entry.remarks,
                createdAt: entry.createdAt,
                updatedAt: entry.updatedAt,
              );
        weekEntries.add(effective);
        total += effective.calculatedScore;
        for (final act in effective.activities) {
          if (act.activityId == 'act-reading' && act.value is num) {
            readingMins += (act.value as num).toDouble();
          } else if (act.activityId == 'act-hearing' && act.value is num) {
            hearingMins += (act.value as num).toDouble();
          }
        }
      }
    }

    final categories = _mockCategorySummaries(weekEntries.length);
    final finalPct = weekEntries.isEmpty
        ? 0.0
        : double.parse(
            ((categories[0].percentage +
                        categories[1].percentage +
                        categories[2].percentage) /
                    3)
                .toStringAsFixed(2),
          );

    return SadhanaSuccess<SadhanaWeek>(
      SadhanaWeek(
        weekStartDate: start,
        weekEndDate: end,
        locked: locked,
        lockedAt: lockUtc,
        weeklyTotalScore: total,
        finalWeeklyPercentage: finalPct,
        configVersion: _configVersion,
        categorySummaries: categories,
        weeklyTargetProgress: <WeeklyTargetProgress>[
          WeeklyTargetProgress(
            activityCode: 'SP_BOOK_READING_MINUTES',
            activityName: 'SP Book Reading',
            totalSoFar: readingMins,
            weeklyTarget: 270,
            maxMarks: 120,
            marksSoFar: (readingMins / 270 * 120).clamp(0, 120),
          ),
          WeeklyTargetProgress(
            activityCode: 'PRESCRIBED_HEARING_MINUTES',
            activityName: 'Prescribed Lecture Hearing',
            totalSoFar: hearingMins,
            weeklyTarget: 180,
            maxMarks: 30,
            marksSoFar: (hearingMins / 180 * 30).clamp(0, 30),
          ),
        ],
        entries: weekEntries,
      ),
    );
  }

  @override
  Future<SadhanaResult<SadhanaEntry>> createEntry(
    SadhanaEntryCreateRequestDto request,
  ) async {
    await _delay();
    final nowUtc = _clock().toUtc();
    final isLocked =
        AppDateTimeUtils.isPastSadhanaLock(nowUtc, request.entryDate);
    if (isLocked) {
      return SadhanaError<SadhanaEntry>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail:
                'This week is permanently locked at Tuesday 12:00 AM IST. New entries are not allowed.',
            code: 'WEEK_LOCKED',
          ),
        ),
      );
    }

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
      cardFillingMarks: 5,
      late: false,
      configVersion: _configVersion,
      locked: false,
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
        newValue: 'Daily entry submitted',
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
                'This week is permanently locked at Tuesday 12:00 AM IST and cannot be edited.',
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
      cardFillingMarks: existing.cardFillingMarks,
      late: existing.late,
      configVersion: _configVersion,
      locked: false,
      remarks: request.remarks ?? existing.remarks,
      createdAt: existing.createdAt,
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
          !entry.entryDate
              .isAfter(currentWeekStart.add(const Duration(days: 6)))) {
        weekScore += entry.calculatedScore;
      }
    }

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
  Future<SadhanaResult<SadhanaStats?>> fetchStats({String? month}) async {
    if (!FeatureFlags.sadhanaStats) {
      return const SadhanaSuccess<SadhanaStats?>(null);
    }
    await _delay();
    return SadhanaSuccess<SadhanaStats?>(
      SadhanaStats(
        currentStreakDays: 12,
        bestStreakDays: 21,
        totalDaysFilled: _entriesByDateKey.length,
        daysFilledInMonth: 18,
        eligibleDaysInMonth: 22,
        monthlyConsistencyPercent: 81.82,
        previousMonthDaysFilled: 28,
        asOfIstDate: AppDateTimeUtils.todayIstDate(),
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

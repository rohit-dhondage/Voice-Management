import '../../../core/config/feature_flags.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/models/decision_request.dart';
import '../../profile/domain/profile_models.dart';
import '../domain/seva_models.dart';
import 'seva_dtos.dart';
import 'seva_repository.dart';

/// Deterministic mock implementing Seva v2 (`openapi.yaml` v0.4.0):
/// - 10 default Sevas (`capacityPerDay`, `frequencyLimit`, `offeringWindow`).
/// - Seva weeks keyed by Monday; next week opens **Saturday 00:00:00 IST**.
/// - Merged 9-value `SevaAssignmentDataStatus` including `RELEASED`.
/// - Completion reporting + resubmission after rejection.
/// - Late reports awaiting verification count toward weekly minimum; rejecting
///   after week end excludes the Seva from the weekly count.
class MockSevaRepository implements SevaRepository {
  MockSevaRepository({
    this.simulatedDelay = const Duration(milliseconds: 250),
    DateTime Function()? clock,
  }) : _clock = clock ?? _defaultClock {
    _seedInitialData();
  }

  static DateTime _defaultClock() => DateTime.now().toUtc();

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const String mockUserId = '00000000-0000-4000-8000-000000000001';
  static const String mockUserName = 'Mock Devotee';

  /// Default 10 Sevas matching BUSINESS_LOGIC_REFERENCE §8–9.
  /// Confirmed: Prasadam Area Cleaning default daily capacity = 2.
  static const List<SevaCatalogueItem> catalogueSeed = <SevaCatalogueItem>[
    SevaCatalogueItem(
      id: 'seva-prasadam-area',
      name: 'Prasadam Area Cleaning',
      description: 'Clean and organise the prasadam hall.',
      capacityPerDay: 2,
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-corridor-area',
      name: 'Corridor Area',
      description: 'Broom and mop the corridor.',
      capacityPerDay: 2,
      frequencyLimit: SevaFrequencyLimit(scope: 'CENTRE', maxDaysPerWeek: 2),
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-temple-hall',
      name: 'Temple Hall',
      description: 'Prepare and tidy the temple hall.',
      capacityPerDay: 1,
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-outside-area',
      name: 'Outside Area',
      description: 'Maintain outside premises.',
      capacityPerDay: 1,
      frequencyLimit: SevaFrequencyLimit(scope: 'CENTRE', maxDaysPerWeek: 2),
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-basin-cleaning',
      name: 'Basin Cleaning',
      description: 'Wash and sanitise hand-wash basins.',
      capacityPerDay: 1,
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-vegetables',
      name: 'Vegetables Purchasing',
      description: 'Purchase fresh vegetables for the kitchen.',
      capacityPerDay: 1,
      frequencyLimit: SevaFrequencyLimit(scope: 'CENTRE', maxDaysPerWeek: 1),
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-morning-offering',
      name: 'Morning Offering',
      description: 'Morning deity offering preparation and distribution.',
      capacityPerDay: 1,
      offeringWindow: SevaOfferingWindow(
        type: SevaOfferingWindowType.morningOffering,
        startTimeIst: '05:00',
        endTimeIst: '10:00',
      ),
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-noon-offering',
      name: 'Noon Offering',
      description: 'Noon deity offering preparation and distribution.',
      capacityPerDay: 1,
      offeringWindow: SevaOfferingWindow(
        type: SevaOfferingWindowType.noonOffering,
        startTimeIst: '11:00',
        endTimeIst: '15:00',
      ),
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-evening-offering',
      name: 'Evening Offering',
      description: 'Evening deity offering preparation and distribution.',
      capacityPerDay: 1,
      offeringWindow: SevaOfferingWindow(
        type: SevaOfferingWindowType.eveningOffering,
        startTimeIst: '17:00',
        endTimeIst: '21:00',
      ),
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-altar-cleaning',
      name: 'Altar Cleaning',
      description: 'Assist with daily altar cleanliness.',
      capacityPerDay: 1,
      active: true,
    ),
  ];

  final List<SevaAssignmentData> _assignments = <SevaAssignmentData>[];
  final List<SevaCompletion> _completions = <SevaCompletion>[];
  final List<SevaReplacementRequestData> _replacements =
      <SevaReplacementRequestData>[];
  int _nextId = 100;

  DateTime _todayIst() {
    final ist = AppDateTimeUtils.toIstWallClock(_clock());
    return DateTime(ist.year, ist.month, ist.day);
  }

  DateTime _weekOpensUtc(DateTime weekStartMonday) {
    final prevSat = weekStartMonday.subtract(const Duration(days: 2));
    return AppDateTimeUtils.istComponentsToUtc(
      year: prevSat.year,
      month: prevSat.month,
      day: prevSat.day,
      hour: 0,
      minute: 0,
      second: 0,
    );
  }

  DateTime _weekLocksUtc(DateTime weekStartMonday) {
    final nextMon = weekStartMonday.add(const Duration(days: 7));
    return AppDateTimeUtils.istComponentsToUtc(
      year: nextMon.year,
      month: nextMon.month,
      day: nextMon.day,
      hour: 0,
      minute: 0,
      second: 0,
    );
  }

  SevaWeekStatus _computeWeekStatus(DateTime weekStartMonday) {
    final nowUtc = _clock().toUtc();
    final opensUtc = _weekOpensUtc(weekStartMonday);
    final startUtc = AppDateTimeUtils.istComponentsToUtc(
      year: weekStartMonday.year,
      month: weekStartMonday.month,
      day: weekStartMonday.day,
      hour: 0,
      minute: 0,
      second: 0,
    );
    final locksUtc = _weekLocksUtc(weekStartMonday);

    if (!nowUtc.isBefore(locksUtc)) return SevaWeekStatus.locked;
    if (!nowUtc.isBefore(startUtc)) return SevaWeekStatus.ongoing;
    if (!nowUtc.isBefore(opensUtc)) return SevaWeekStatus.requestsOpen;
    return SevaWeekStatus.upcoming;
  }

  void _seedInitialData() {
    final today = _todayIst();
    final weekStart = AppDateTimeUtils.weekStartMonday(today);
    final prevWeekEnd = weekStart.subtract(const Duration(days: 2));

    _assignments.addAll(<SevaAssignmentData>[
      SevaAssignmentData(
        id: 'asg-1',
        devoteeId: mockUserId,
        devoteeName: mockUserName,
        sevaId: 'seva-morning-offering',
        sevaName: 'Morning Offering',
        assignmentDate: weekStart,
        status: SevaAssignmentDataStatus.assigned,
      ),
      SevaAssignmentData(
        id: 'asg-2',
        devoteeId: mockUserId,
        devoteeName: mockUserName,
        sevaId: 'seva-prasadam-area',
        sevaName: 'Prasadam Hall Area',
        assignmentDate: weekStart.add(const Duration(days: 1)),
        status: SevaAssignmentDataStatus.awaitingVerification,
      ),
      SevaAssignmentData(
        id: 'asg-3',
        devoteeId: mockUserId,
        devoteeName: mockUserName,
        sevaId: 'seva-noon-offering',
        sevaName: 'Noon Offering',
        assignmentDate: prevWeekEnd,
        status: SevaAssignmentDataStatus.rejected,
      ),
      SevaAssignmentData(
        id: 'asg-4',
        devoteeId: mockUserId,
        devoteeName: mockUserName,
        sevaId: 'seva-outside-area',
        sevaName: 'Outside Area',
        assignmentDate: weekStart.add(const Duration(days: 3)),
        status: SevaAssignmentDataStatus.released,
      ),
      SevaAssignmentData(
        id: 'asg-5',
        devoteeId: 'u-dhruv',
        devoteeName: 'Dhruv Pr',
        sevaId: 'seva-prasadam-area',
        sevaName: 'Prasadam Hall Area',
        assignmentDate: weekStart.add(const Duration(days: 1)),
        status: SevaAssignmentDataStatus.verified,
      ),
      SevaAssignmentData(
        id: 'asg-6',
        devoteeId: 'u-shravan',
        devoteeName: 'Shravan Pr',
        sevaId: 'seva-evening-offering',
        sevaName: 'Evening Offering',
        assignmentDate: weekStart,
        status: SevaAssignmentDataStatus.verified,
      ),
      SevaAssignmentData(
        id: 'asg-7',
        devoteeId: 'u-ravi',
        devoteeName: 'Ravi Pr',
        sevaId: 'seva-temple-hall',
        sevaName: 'Temple Hall',
        assignmentDate: weekStart.add(const Duration(days: 2)),
        status: SevaAssignmentDataStatus.lateVerified,
      ),
    ]);

    _completions.addAll(<SevaCompletion>[
      SevaCompletion(
        id: 'cmp-1',
        assignmentId: 'asg-2',
        completed: true,
        reportedAt: _clock().subtract(const Duration(hours: 6)),
        verificationStatus: SevaVerificationStatus.awaitingVerification,
        remarks: 'Completed hall sweeping and wiping.',
      ),
      SevaCompletion(
        id: 'cmp-2',
        assignmentId: 'asg-3',
        completed: true,
        reportedAt: _clock().subtract(const Duration(days: 2)),
        verificationStatus: SevaVerificationStatus.rejected,
        remarks: 'Finished distribution.',
        rejectionReason:
            'Please check with the kitchen team before closing the offering table.',
      ),
    ]);

    _replacements.add(
      SevaReplacementRequestData(
        id: 'rep-1',
        assignmentId: 'asg-6',
        sevaName: 'Evening Offering',
        assignmentDate: weekStart.add(const Duration(days: 4)),
        senderId: 'u-shravan',
        senderName: 'Shravan Pr',
        recipientId: mockUserId,
        recipientName: mockUserName,
        status: SevaReplacementStatus.pending,
        createdAt: _clock().subtract(const Duration(hours: 3)),
      ),
    );
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  SevaError<T> _featureDisabled<T>(String feature) => SevaError<T>(
        AppFailure.fromProblemDetail(
          ProblemDetail(
            type: 'about:blank',
            title: 'Feature Disabled',
            status: 501,
            detail: '$feature is pending contract approval.',
            code: 'FEATURE_DISABLED',
          ),
        ),
      );

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Future<SevaResult<List<SevaCatalogueItem>>> fetchCatalogue({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return const SevaSuccess<List<SevaCatalogueItem>>(catalogueSeed);
  }

  @override
  Future<SevaResult<WeeklySevaRosterData>> fetchWeeklyRoster(
    DateTime weekStartDate,
  ) async {
    await _delay();
    final monday = AppDateTimeUtils.weekStartMonday(weekStartDate);
    final sunday = monday.add(const Duration(days: 6));
    final cells = <WeeklySevaRosterCell>[];

    for (var dayIndex = 0; dayIndex < 7; dayIndex++) {
      final date = monday.add(Duration(days: dayIndex));
      for (final item in catalogueSeed) {
        final dayAssignments = _assignments
            .where(
              (a) =>
                  a.sevaId == item.id &&
                  _sameDay(a.assignmentDate, date) &&
                  a.status != SevaAssignmentDataStatus.released,
            )
            .toList(growable: false);
        final vacant =
            (item.capacityPerDay - dayAssignments.length).clamp(0, item.capacityPerDay);
        cells.add(
          WeeklySevaRosterCell(
            sevaId: item.id,
            sevaName: item.name,
            date: date,
            capacity: item.capacityPerDay,
            vacantCount: vacant,
            assignments: dayAssignments,
          ),
        );
      }
    }

    return SevaSuccess<WeeklySevaRosterData>(
      WeeklySevaRosterData(
        weekStartDate: monday,
        weekEndDate: sunday,
        cells: cells,
      ),
    );
  }

  @override
  Future<SevaResult<List<SevaAssignmentData>>> fetchMyAssignments({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    final mine = _assignments
        .where((a) => a.devoteeId == mockUserId)
        .toList(growable: false)
      ..sort((a, b) => a.assignmentDate.compareTo(b.assignmentDate));
    return SevaSuccess<List<SevaAssignmentData>>(mine);
  }

  @override
  Future<SevaResult<SevaAssignmentData>> fetchAssignmentById(
    String assignmentId,
  ) async {
    await _delay();
    final found =
        _assignments.where((a) => a.id == assignmentId).firstOrNull;
    if (found == null) {
      return SevaError<SevaAssignmentData>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva assignment not found.',
            code: 'NOT_FOUND',
          ),
        ),
      );
    }
    return SevaSuccess<SevaAssignmentData>(found);
  }

  @override
  Future<SevaResult<SevaCompletion>> reportCompletion(
    String assignmentId,
    SevaCompletionReportRequestDto request,
  ) async {
    await _delay();
    final idx = _assignments.indexWhere((a) => a.id == assignmentId);
    if (idx == -1) {
      return SevaError<SevaCompletion>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva assignment not found.',
            code: 'NOT_FOUND',
          ),
        ),
      );
    }

    final existing = _assignments[idx];
    if (!existing.status.canReportCompletion) {
      return SevaError<SevaCompletion>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Completion cannot be reported for this Seva status.',
            code: 'INVALID_STATUS',
          ),
        ),
      );
    }

    final nowUtc = _clock().toUtc();
    final assignmentWeekStart =
        AppDateTimeUtils.weekStartMonday(existing.assignmentDate);
    final isLate = _computeWeekStatus(assignmentWeekStart) ==
        SevaWeekStatus.locked;
    final nextVerification = isLate
        ? SevaVerificationStatus.lateAwaitingVerification
        : SevaVerificationStatus.awaitingVerification;
    final nextAssignmentStatus = isLate
        ? SevaAssignmentDataStatus.lateAwaitingVerification
        : SevaAssignmentDataStatus.awaitingVerification;

    final completion = SevaCompletion(
      id: 'cmp-${_nextId++}',
      assignmentId: assignmentId,
      completed: request.completed,
      reportedAt: nowUtc,
      verificationStatus: nextVerification,
      remarks: request.remarks,
    );
    _completions.insert(0, completion);
    _assignments[idx] = SevaAssignmentData(
      id: existing.id,
      devoteeId: existing.devoteeId,
      devoteeName: existing.devoteeName,
      sevaId: existing.sevaId,
      sevaName: existing.sevaName,
      assignmentDate: existing.assignmentDate,
      status: nextAssignmentStatus,
    );
    return SevaSuccess<SevaCompletion>(completion);
  }

  @override
  Future<SevaResult<List<SevaCompletion>>> fetchMyCompletions({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return SevaSuccess<List<SevaCompletion>>(
      List<SevaCompletion>.unmodifiable(_completions),
    );
  }

  @override
  Future<SevaResult<SevaWeekStatusData?>> fetchWeekStatus(
    DateTime weekStartDate,
  ) async {
    if (!FeatureFlags.sevaWeekStatus) {
      return const SevaSuccess<SevaWeekStatusData?>(null);
    }
    await _delay();
    final monday = AppDateTimeUtils.weekStartMonday(weekStartDate);
    return SevaSuccess<SevaWeekStatusData?>(
      SevaWeekStatusData(
        weekStartDate: monday,
        weekEndDate: monday.add(const Duration(days: 6)),
        status: _computeWeekStatus(monday),
        opensAtUtc: _weekOpensUtc(monday),
        locksAtUtc: _weekLocksUtc(monday),
      ),
    );
  }

  @override
  Future<SevaResult<List<SevaAvailabilityItem>>> fetchAvailability(
    DateTime date,
  ) async {
    if (!FeatureFlags.sevaAvailability) {
      return const SevaSuccess<List<SevaAvailabilityItem>>(
        <SevaAvailabilityItem>[],
      );
    }
    await _delay();
    final normalized = DateTime(date.year, date.month, date.day);
    final weekStart = AppDateTimeUtils.weekStartMonday(normalized);
    final weekStatus = _computeWeekStatus(weekStart);
    final today = _todayIst();
    final items = <SevaAvailabilityItem>[];

    for (final cat in catalogueSeed) {
      final activeAssignments = _assignments
          .where(
            (a) =>
                a.sevaId == cat.id &&
                _sameDay(a.assignmentDate, normalized) &&
                a.status != SevaAssignmentDataStatus.released,
          )
          .toList(growable: false);
      final vacant = (cat.capacityPerDay - activeAssignments.length)
          .clamp(0, cat.capacityPerDay);
      final heldByMe =
          activeAssignments.any((a) => a.devoteeId == mockUserId);

      SevaNotBookableReason? reason;
      if (heldByMe) {
        reason = SevaNotBookableReason.alreadyBookedByYou;
      } else if (normalized.isBefore(today)) {
        reason = SevaNotBookableReason.datePassed;
      } else if (weekStatus == SevaWeekStatus.upcoming ||
          weekStatus == SevaWeekStatus.locked) {
        reason = SevaNotBookableReason.weekNotOpen;
      } else if (vacant == 0) {
        reason = SevaNotBookableReason.full;
      }

      items.add(
        SevaAvailabilityItem(
          sevaId: cat.id,
          sevaName: cat.name,
          date: normalized,
          capacity: cat.capacityPerDay,
          assignedDevoteeNames:
              activeAssignments.map((a) => a.devoteeName).toList(growable: false),
          vacantCount: vacant,
          heldByMe: heldByMe,
          bookable: reason == null,
          notBookableReasonCode: reason,
        ),
      );
    }

    return SevaSuccess<List<SevaAvailabilityItem>>(items);
  }

  @override
  Future<SevaResult<SevaAssignmentData>> bookSeva(
    SevaBookingCreateRequestDto request,
  ) async {
    if (!FeatureFlags.sevaDirectBooking) {
      return _featureDisabled<SevaAssignmentData>('Direct Seva booking');
    }
    await _delay();
    final cat = catalogueSeed.where((c) => c.id == request.sevaId).firstOrNull;
    if (cat == null) {
      return SevaError<SevaAssignmentData>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva not found.',
            code: 'NOT_FOUND',
          ),
        ),
      );
    }

    final normalized =
        DateTime(request.date.year, request.date.month, request.date.day);
    final weekStart = AppDateTimeUtils.weekStartMonday(normalized);
    final status = _computeWeekStatus(weekStart);
    if (status == SevaWeekStatus.upcoming || status == SevaWeekStatus.locked) {
      return SevaError<SevaAssignmentData>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This Seva week is not open for booking.',
            code: 'DATE_NOT_BOOKABLE',
          ),
        ),
      );
    }

    final activeForDay = _assignments
        .where(
          (a) =>
              a.sevaId == cat.id &&
              _sameDay(a.assignmentDate, normalized) &&
              a.status != SevaAssignmentDataStatus.released,
        )
        .toList(growable: false);
    if (activeForDay.any((a) => a.devoteeId == mockUserId)) {
      return SevaError<SevaAssignmentData>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'You already hold this Seva on the selected date.',
            code: 'ALREADY_BOOKED',
          ),
        ),
      );
    }
    if (activeForDay.length >= cat.capacityPerDay) {
      return SevaError<SevaAssignmentData>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This Seva is already full for the selected date.',
            code: 'SEVA_FULL',
          ),
        ),
      );
    }

    final created = SevaAssignmentData(
      id: 'asg-${_nextId++}',
      devoteeId: mockUserId,
      devoteeName: mockUserName,
      sevaId: cat.id,
      sevaName: cat.name,
      assignmentDate: normalized,
      status: SevaAssignmentDataStatus.assigned,
    );
    _assignments.add(created);
    return SevaSuccess<SevaAssignmentData>(created);
  }

  /// Late reports awaiting verification count as done toward weekly minimum;
  /// `REJECTED` / `LATE_REJECTED` (including post-week-end rejections) are
  /// excluded so the weekly count recalculates automatically.
  @override
  Future<SevaResult<SevaWeeklyProgressData?>> fetchWeeklyProgress(
    DateTime weekStartDate,
  ) async {
    if (!FeatureFlags.sevaWeeklyProgress) {
      return const SevaSuccess<SevaWeeklyProgressData?>(null);
    }
    await _delay();
    final monday = AppDateTimeUtils.weekStartMonday(weekStartDate);
    final sunday = monday.add(const Duration(days: 6));
    final weekMine = _assignments.where(
      (a) =>
          a.devoteeId == mockUserId &&
          !a.assignmentDate.isBefore(monday) &&
          !a.assignmentDate.isAfter(sunday) &&
          a.status != SevaAssignmentDataStatus.released &&
          !a.status.isRejected,
    );
    final booked = weekMine.length;
    final awaiting = weekMine
        .where(
          (a) =>
              a.status == SevaAssignmentDataStatus.awaitingVerification ||
              a.status == SevaAssignmentDataStatus.lateAwaitingVerification,
        )
        .length;
    final verified = weekMine.where((a) => a.status.isVerified).length;
    const required = 4;

    return SevaSuccess<SevaWeeklyProgressData?>(
      SevaWeeklyProgressData(
        weekStartDate: monday,
        requiredCount: required,
        bookedCount: booked,
        awaitingVerificationCount: awaiting,
        verifiedCount: verified,
        remainingCount: (required - booked).clamp(0, required),
        minimumPaused: false,
      ),
    );
  }

  @override
  Future<SevaResult<List<SevaReplacementCandidate>>> fetchReplacementCandidates(
    String assignmentId,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return const SevaSuccess<List<SevaReplacementCandidate>>(
        <SevaReplacementCandidate>[],
      );
    }
    await _delay();
    return const SevaSuccess<List<SevaReplacementCandidate>>(
      <SevaReplacementCandidate>[
        SevaReplacementCandidate(
          id: 'u-dhruv',
          uniqueId: 'GGD-00018',
          fullName: 'Dhruv Pr',
          groupName: 'Arjuna',
        ),
        SevaReplacementCandidate(
          id: 'u-ravi',
          uniqueId: 'GGD-00002',
          fullName: 'Ravi Pr',
          groupName: 'Yudhishtir',
        ),
      ],
    );
  }

  @override
  Future<SevaResult<List<SevaReplacementRequestData>>> sendReplacementRequests(
    String assignmentId,
    SevaReplacementRequestCreateDto request,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return _featureDisabled<List<SevaReplacementRequestData>>(
        'Peer replacement requests',
      );
    }
    await _delay();
    final assignment =
        _assignments.where((a) => a.id == assignmentId).firstOrNull;
    if (assignment == null) {
      return SevaError<List<SevaReplacementRequestData>>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva assignment not found.',
            code: 'NOT_FOUND',
          ),
        ),
      );
    }
    final created = request.recipientIds
        .map(
          (recipientId) => SevaReplacementRequestData(
            id: 'rep-${_nextId++}',
            assignmentId: assignmentId,
            sevaName: assignment.sevaName,
            assignmentDate: assignment.assignmentDate,
            senderId: mockUserId,
            senderName: mockUserName,
            recipientId: recipientId,
            recipientName: recipientId == 'u-dhruv' ? 'Dhruv Pr' : 'Ravi Pr',
            status: SevaReplacementStatus.pending,
            createdAt: _clock().toUtc(),
          ),
        )
        .toList(growable: false);
    _replacements.insertAll(0, created);
    return SevaSuccess<List<SevaReplacementRequestData>>(created);
  }

  @override
  Future<SevaResult<List<SevaReplacementRequestData>>>
      fetchIncomingReplacements({
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return const SevaSuccess<List<SevaReplacementRequestData>>(
        <SevaReplacementRequestData>[],
      );
    }
    await _delay();
    return SevaSuccess<List<SevaReplacementRequestData>>(
      _replacements
          .where((r) => r.recipientId == mockUserId)
          .toList(growable: false),
    );
  }

  @override
  Future<SevaResult<List<SevaReplacementRequestData>>>
      fetchOutgoingReplacements({
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return const SevaSuccess<List<SevaReplacementRequestData>>(
        <SevaReplacementRequestData>[],
      );
    }
    await _delay();
    return SevaSuccess<List<SevaReplacementRequestData>>(
      _replacements
          .where((r) => r.senderId == mockUserId)
          .toList(growable: false),
    );
  }

  @override
  Future<SevaResult<SevaReplacementRequestData>> decideReplacement(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return _featureDisabled<SevaReplacementRequestData>(
        'Peer replacement decision',
      );
    }
    await _delay();
    final idx = _replacements.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return SevaError<SevaReplacementRequestData>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Replacement request not found.',
            code: 'NOT_FOUND',
          ),
        ),
      );
    }
    final existing = _replacements[idx];
    final updated = SevaReplacementRequestData(
      id: existing.id,
      assignmentId: existing.assignmentId,
      sevaName: existing.sevaName,
      assignmentDate: existing.assignmentDate,
      senderId: existing.senderId,
      senderName: existing.senderName,
      recipientId: existing.recipientId,
      recipientName: existing.recipientName,
      status: decision.decision == DecisionAction.approve
          ? SevaReplacementStatus.accepted
          : SevaReplacementStatus.rejected,
      createdAt: existing.createdAt,
    );
    _replacements[idx] = updated;
    return SevaSuccess<SevaReplacementRequestData>(updated);
  }

  @override
  Future<SevaResult<SevaReplacementRequestData>> cancelReplacement(
    String requestId,
  ) async {
    if (!FeatureFlags.sevaPeerReplacement) {
      return _featureDisabled<SevaReplacementRequestData>(
        'Peer replacement cancellation',
      );
    }
    await _delay();
    final idx = _replacements.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return SevaError<SevaReplacementRequestData>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Replacement request not found.',
            code: 'NOT_FOUND',
          ),
        ),
      );
    }
    final existing = _replacements[idx];
    final updated = SevaReplacementRequestData(
      id: existing.id,
      assignmentId: existing.assignmentId,
      sevaName: existing.sevaName,
      assignmentDate: existing.assignmentDate,
      senderId: existing.senderId,
      senderName: existing.senderName,
      recipientId: existing.recipientId,
      recipientName: existing.recipientName,
      status: SevaReplacementStatus.cancelled,
      createdAt: existing.createdAt,
    );
    _replacements[idx] = updated;
    return SevaSuccess<SevaReplacementRequestData>(updated);
  }

  @override
  Future<SevaResult<List<AuditHistoryItem>>> fetchAssignmentHistory(
    String assignmentId,
  ) async {
    await _delay();
    return SevaSuccess<List<AuditHistoryItem>>(<AuditHistoryItem>[
      AuditHistoryItem(
        id: 'sa-hist-1',
        action: 'ASSIGNED',
        actorId: 'system',
        actorName: 'Seva Roster',
        newValue: 'ASSIGNED',
        timestamp: _clock().toUtc().subtract(const Duration(days: 1)),
      ),
    ]);
  }
}

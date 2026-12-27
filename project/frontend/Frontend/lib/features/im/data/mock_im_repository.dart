import '../../../core/config/feature_flags.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/models/decision_request.dart';
import '../../seva/data/mock_seva_repository.dart';
import '../../seva/domain/seva_models.dart';
import '../domain/im_models.dart';
import 'im_dtos.dart';
import 'im_repository.dart';

/// Deterministic mock implementing IM v0.4.0 business rules:
/// - IM is a devotee account (`DEVOTEE` + `isIm=true`), never a preacher, exempt from Seva.
/// - `PATCH /im/seva/catalogue/{id}` rejects capacity < max already assigned on future dates.
/// - `overrideFrequencyLimit=true` requires a non-empty `overrideReason`.
/// - Completion rejection requires a non-empty reason; only `VERIFIED` / `LATE_VERIFIED` count.
/// - `POST /im/appointments/resign` ends the active appointment immediately.
/// - All `x-proposed` endpoints are strictly gated behind [FeatureFlags].
class MockImRepository implements ImRepository {
  MockImRepository({
    this.simulatedDelay = const Duration(milliseconds: 250),
    DateTime Function()? clock,
  }) : _clock = clock ?? _defaultClock {
    _seed();
  }

  static DateTime _defaultClock() => DateTime.now().toUtc();

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const String mockCentreId = 'c-ggd';
  static const String mockImUserId = '00000000-0000-4000-8000-000000000003';
  static const String mockPreacherUserId = '00000000-0000-4000-8000-000000000002';

  final List<SevaCatalogueItem> _catalogue = <SevaCatalogueItem>[];
  final List<SevaAssignmentData> _assignments = <SevaAssignmentData>[];
  final List<SevaCompletion> _completions = <SevaCompletion>[];
  final List<ImDevoteeLookupItem> _devotees = <ImDevoteeLookupItem>[];
  final List<ImAppointmentData> _appointments = <ImAppointmentData>[];
  int _nextId = 200;

  DateTime _todayIst() {
    final ist = AppDateTimeUtils.toIstWallClock(_clock());
    return DateTime(ist.year, ist.month, ist.day);
  }

  void _seed() {
    final today = _todayIst();
    _catalogue.addAll(MockSevaRepository.catalogueSeed);

    _assignments.addAll(<SevaAssignmentData>[
      SevaAssignmentData(
        id: 'iasg-1',
        devoteeId: 'u-dev-1',
        devoteeName: 'Dhruv Pr',
        sevaId: 'seva-prasadam-area',
        sevaName: 'Prasadam Hall Area',
        assignmentDate: today.add(const Duration(days: 1)),
        status: SevaAssignmentDataStatus.assigned,
      ),
      SevaAssignmentData(
        id: 'iasg-2',
        devoteeId: 'u-dev-2',
        devoteeName: 'Ravi Pr',
        sevaId: 'seva-prasadam-area',
        sevaName: 'Prasadam Hall Area',
        assignmentDate: today.add(const Duration(days: 1)),
        status: SevaAssignmentDataStatus.assigned,
      ),
      SevaAssignmentData(
        id: 'iasg-3',
        devoteeId: 'u-dev-1',
        devoteeName: 'Dhruv Pr',
        sevaId: 'seva-corridor-area',
        sevaName: 'Corridor Area',
        assignmentDate: today.add(const Duration(days: 2)),
        status: SevaAssignmentDataStatus.released,
      ),
    ]);

    _completions.addAll(<SevaCompletion>[
      SevaCompletion(
        id: 'icmp-1',
        assignmentId: 'iasg-1',
        completed: true,
        reportedAt: _clock().subtract(const Duration(hours: 2)),
        verificationStatus: SevaVerificationStatus.awaitingVerification,
        remarks: 'Completed morning preparation on time.',
      ),
      SevaCompletion(
        id: 'icmp-2',
        assignmentId: 'iasg-2',
        completed: true,
        reportedAt: _clock().subtract(const Duration(days: 1)),
        verificationStatus: SevaVerificationStatus.lateAwaitingVerification,
        remarks: 'Reported late after evening class.',
      ),
    ]);

    _devotees.addAll(const <ImDevoteeLookupItem>[
      ImDevoteeLookupItem(
        id: 'u-dev-1',
        uniqueId: 'GGD-00018',
        fullName: 'Dhruv Pr',
        groupName: 'Arjuna',
        onBreak: false,
        weeklyRequired: 4,
        weeklyBooked: 2,
        weeklyVerified: 1,
      ),
      ImDevoteeLookupItem(
        id: 'u-dev-2',
        uniqueId: 'GGD-00002',
        fullName: 'Ravi Pr',
        groupName: 'Yudhishtir',
        onBreak: true,
        weeklyRequired: 4,
        weeklyBooked: 1,
        weeklyVerified: 0,
      ),
    ]);

    _appointments.addAll(<ImAppointmentData>[
      ImAppointmentData(
        id: 'appt-active',
        centreId: mockCentreId,
        devoteeId: mockImUserId,
        devoteeName: 'Mock IM',
        status: ImAppointmentStatus.active,
        startedAt: DateTime.utc(2026, 10, 1, 6, 0),
      ),
      ImAppointmentData(
        id: 'appt-old',
        centreId: mockCentreId,
        devoteeId: 'u-prev-im',
        devoteeName: 'Former IM Pr',
        status: ImAppointmentStatus.ended,
        startedAt: DateTime.utc(2026, 4, 1, 6, 0),
        endedAt: DateTime.utc(2026, 9, 30, 18, 0),
      ),
    ]);
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  ImError<T> _error<T>(int status, String code, String detail, {String title = 'Error'}) =>
      ImError<T>(
        AppFailure.fromProblemDetail(
          ProblemDetail(
            type: 'about:blank',
            title: title,
            status: status,
            detail: detail,
            code: code,
          ),
        ),
      );

  ImError<T> _featureDisabled<T>(String feature) =>
      _error<T>(501, 'FEATURE_DISABLED', '$feature is pending contract approval.', title: 'Feature Disabled');

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _assignedCountOn(String sevaId, DateTime date) => _assignments
      .where(
        (a) =>
            a.sevaId == sevaId &&
            _sameDay(a.assignmentDate, date) &&
            a.status != SevaAssignmentDataStatus.released,
      )
      .length;

  @override
  Future<ImResult<ImDashboardData>> fetchDashboard() async {
    await _delay();
    final activeBookings = _assignments
        .where((a) => a.status != SevaAssignmentDataStatus.released)
        .length;
    final pendingCompletions = _completions
        .where(
          (c) =>
              c.verificationStatus ==
                  SevaVerificationStatus.awaitingVerification ||
              c.verificationStatus ==
                  SevaVerificationStatus.lateAwaitingVerification,
        )
        .length;
    final shortagesRes = await fetchShortages();
    final shortageCount = shortagesRes is ImSuccess<List<SevaShortageItem>>
        ? shortagesRes.value.length
        : 0;
    return ImSuccess<ImDashboardData>(
      ImDashboardData(
        centreId: mockCentreId,
        totalBookingsCount: activeBookings,
        pendingReplacementsCount: 1,
        pendingCompletionsCount: pendingCompletions,
        activeShortagesCount: shortageCount,
      ),
    );
  }

  @override
  Future<ImResult<List<SevaCatalogueItem>>> fetchCatalogue() async {
    await _delay();
    return ImSuccess<List<SevaCatalogueItem>>(
      List<SevaCatalogueItem>.unmodifiable(_catalogue),
    );
  }

  @override
  Future<ImResult<SevaCatalogueItem>> updateSevaCapacity(
    String sevaId,
    ImSevaCapacityUpdateRequestDto request,
  ) async {
    await _delay();
    if (request.capacityPerDay < 1) {
      return _error<SevaCatalogueItem>(
        400,
        'VALIDATION_ERROR',
        'Daily capacity must be at least 1.',
        title: 'Validation Failed',
      );
    }
    final idx = _catalogue.indexWhere((c) => c.id == sevaId);
    if (idx == -1) {
      return _error<SevaCatalogueItem>(404, 'NOT_FOUND', 'Seva not found.');
    }

    final today = _todayIst();
    var maxAssignedFuture = 0;
    for (var day = 0; day < 14; day++) {
      final targetDate = today.add(Duration(days: day));
      final count = _assignedCountOn(sevaId, targetDate);
      if (count > maxAssignedFuture) maxAssignedFuture = count;
    }

    if (request.capacityPerDay < maxAssignedFuture) {
      return _error<SevaCatalogueItem>(
        409,
        'CAPACITY_BELOW_ASSIGNED',
        'New capacity (${request.capacityPerDay}) cannot be lower than already assigned ($maxAssignedFuture) on a future date.',
        title: 'Conflict',
      );
    }

    final existing = _catalogue[idx];
    final updated = SevaCatalogueItem(
      id: existing.id,
      name: existing.name,
      description: existing.description,
      capacityPerDay: request.capacityPerDay,
      frequencyLimit: existing.frequencyLimit,
      offeringWindow: existing.offeringWindow,
      groupEligibility: existing.groupEligibility,
      isCustom: existing.isCustom,
      activeDates: existing.activeDates,
      active: existing.active,
    );
    _catalogue[idx] = updated;
    return ImSuccess<SevaCatalogueItem>(updated);
  }

  @override
  Future<ImResult<SevaAssignmentData>> createAssignment(
    SevaAssignmentCreateRequestDto request,
  ) async {
    await _delay();
    if (request.devoteeId == mockImUserId) {
      return _error<SevaAssignmentData>(
        409,
        'IM_EXEMPT',
        'Active IM accounts are exempt from Seva and cannot be assigned.',
        title: 'Conflict',
      );
    }
    if (request.overrideFrequencyLimit &&
        (request.overrideReason == null ||
            request.overrideReason!.trim().isEmpty)) {
      return _error<SevaAssignmentData>(
        400,
        'VALIDATION_ERROR',
        'A non-empty override reason is required when overriding the frequency limit.',
        title: 'Validation Failed',
      );
    }

    final cat = _catalogue.where((c) => c.id == request.sevaId).firstOrNull;
    if (cat == null) {
      return _error<SevaAssignmentData>(404, 'NOT_FOUND', 'Seva not found.');
    }

    final devoteeName = _devotees
            .where((d) => d.id == request.devoteeId)
            .map((d) => d.fullName)
            .firstOrNull ??
        request.devoteeId;

    final created = SevaAssignmentData(
      id: 'iasg-${_nextId++}',
      devoteeId: request.devoteeId,
      devoteeName: devoteeName,
      sevaId: cat.id,
      sevaName: cat.name,
      assignmentDate: request.assignmentDate,
      status: SevaAssignmentDataStatus.assigned,
    );
    _assignments.insert(0, created);
    return ImSuccess<SevaAssignmentData>(created);
  }

  @override
  Future<ImResult<SevaAssignmentData>> updateAssignment(
    String assignmentId,
    SevaAssignmentUpdateRequestDto request,
  ) async {
    await _delay();
    final idx = _assignments.indexWhere((a) => a.id == assignmentId);
    if (idx == -1) {
      return _error<SevaAssignmentData>(
        404,
        'NOT_FOUND',
        'Seva assignment not found.',
      );
    }
    final existing = _assignments[idx];
    final nextStatus = request.status != null
        ? SevaAssignmentDataStatus.fromApi(request.status!)
        : existing.status;
    final updated = SevaAssignmentData(
      id: existing.id,
      devoteeId: request.devoteeId ?? existing.devoteeId,
      devoteeName: existing.devoteeName,
      sevaId: existing.sevaId,
      sevaName: existing.sevaName,
      assignmentDate: request.assignmentDate ?? existing.assignmentDate,
      status: nextStatus,
    );
    _assignments[idx] = updated;
    return ImSuccess<SevaAssignmentData>(updated);
  }

  @override
  Future<ImResult<List<SevaCompletion>>> fetchPendingCompletions({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return ImSuccess<List<SevaCompletion>>(
      List<SevaCompletion>.unmodifiable(_completions),
    );
  }

  @override
  Future<ImResult<SevaCompletion>> decideCompletion(
    String completionId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    if (decision.decision == DecisionAction.reject &&
        (decision.reason == null || decision.reason!.trim().length < 3)) {
      return _error<SevaCompletion>(
        400,
        'VALIDATION_ERROR',
        'A clear rejection reason (at least 3 characters) is mandatory.',
        title: 'Validation Failed',
      );
    }
    final idx = _completions.indexWhere((c) => c.id == completionId);
    if (idx == -1) {
      return _error<SevaCompletion>(
        404,
        'NOT_FOUND',
        'Completion report not found.',
      );
    }
    final existing = _completions[idx];
    final isLate = existing.verificationStatus ==
        SevaVerificationStatus.lateAwaitingVerification;
    final nextStatus = decision.decision == DecisionAction.approve
        ? (isLate
            ? SevaVerificationStatus.lateVerified
            : SevaVerificationStatus.verified)
        : (isLate
            ? SevaVerificationStatus.lateRejected
            : SevaVerificationStatus.rejected);

    final updated = SevaCompletion(
      id: existing.id,
      assignmentId: existing.assignmentId,
      completed: existing.completed,
      reportedAt: existing.reportedAt,
      verificationStatus: nextStatus,
      remarks: existing.remarks,
      rejectionReason: decision.decision == DecisionAction.reject
          ? decision.reason?.trim()
          : null,
    );
    _completions[idx] = updated;
    return ImSuccess<SevaCompletion>(updated);
  }

  @override
  Future<ImResult<List<SevaShortageItem>>> fetchShortages({
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    final targetDate = fromDate ?? _todayIst().add(const Duration(days: 1));
    final shortages = <SevaShortageItem>[];
    for (final cat in _catalogue) {
      final assigned = _assignedCountOn(cat.id, targetDate);
      if (assigned < cat.capacityPerDay) {
        shortages.add(
          SevaShortageItem(
            sevaId: cat.id,
            sevaName: cat.name,
            date: targetDate,
            requiredCount: cat.capacityPerDay,
            assignedCount: assigned,
            shortageCount: cat.capacityPerDay - assigned,
          ),
        );
      }
    }
    return ImSuccess<List<SevaShortageItem>>(shortages);
  }

  @override
  Future<ImResult<ImAppointmentData>> resignAppointment() async {
    await _delay();
    final idx =
        _appointments.indexWhere((a) => a.status == ImAppointmentStatus.active);
    if (idx == -1) {
      return _error<ImAppointmentData>(
        404,
        'NOT_FOUND',
        'No active IM appointment found.',
      );
    }
    final existing = _appointments[idx];
    final ended = ImAppointmentData(
      id: existing.id,
      centreId: existing.centreId,
      devoteeId: existing.devoteeId,
      devoteeName: existing.devoteeName,
      status: ImAppointmentStatus.ended,
      startedAt: existing.startedAt,
      endedAt: _clock().toUtc(),
    );
    _appointments[idx] = ended;
    return ImSuccess<ImAppointmentData>(ended);
  }

  /// Exposes seeded assignments cleanly for mock UI display (read-only list).
  List<SevaAssignmentData> get seededAssignments =>
      List<SevaAssignmentData>.unmodifiable(_assignments);

  @override
  Future<ImResult<List<SevaAvailabilityItem>>> fetchDayTable(
    DateTime date,
  ) async {
    if (!FeatureFlags.imDayTable) {
      return const ImSuccess<List<SevaAvailabilityItem>>(
        <SevaAvailabilityItem>[],
      );
    }
    await _delay();
    final items = _catalogue.map((cat) {
      final active = _assignments
          .where(
            (a) =>
                a.sevaId == cat.id &&
                _sameDay(a.assignmentDate, date) &&
                a.status != SevaAssignmentDataStatus.released,
          )
          .toList(growable: false);
      return SevaAvailabilityItem(
        sevaId: cat.id,
        sevaName: cat.name,
        date: date,
        capacity: cat.capacityPerDay,
        assignedDevoteeNames:
            active.map((a) => a.devoteeName).toList(growable: false),
        vacantCount:
            (cat.capacityPerDay - active.length).clamp(0, cat.capacityPerDay),
        heldByMe: false,
        bookable: false,
      );
    }).toList(growable: false);
    return ImSuccess<List<SevaAvailabilityItem>>(items);
  }

  @override
  Future<ImResult<List<ImDevoteeLookupItem>>> fetchDevotees({
    DateTime? date,
    String? sevaId,
    bool? needsSeva,
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.imDevoteeLookup) {
      return const ImSuccess<List<ImDevoteeLookupItem>>(
        <ImDevoteeLookupItem>[],
      );
    }
    await _delay();
    final filtered = needsSeva == true
        ? _devotees
            .where((d) => !d.onBreak && d.weeklyBooked < d.weeklyRequired)
            .toList(growable: false)
        : List<ImDevoteeLookupItem>.unmodifiable(_devotees);
    return ImSuccess<List<ImDevoteeLookupItem>>(filtered);
  }

  @override
  Future<ImResult<void>> endDevoteeBreak(String devoteeId) async {
    if (!FeatureFlags.imDevoteeLookup) {
      return _featureDisabled<void>('Ending devotee break');
    }
    await _delay();
    final idx = _devotees.indexWhere((d) => d.id == devoteeId);
    if (idx == -1) return _error<void>(404, 'NOT_FOUND', 'Devotee not found.');
    final d = _devotees[idx];
    _devotees[idx] = ImDevoteeLookupItem(
      id: d.id,
      uniqueId: d.uniqueId,
      fullName: d.fullName,
      groupName: d.groupName,
      onBreak: false,
      weeklyRequired: d.weeklyRequired,
      weeklyBooked: d.weeklyBooked,
      weeklyVerified: d.weeklyVerified,
    );
    return const ImSuccess<void>(null);
  }

  @override
  Future<ImResult<SevaCatalogueItem>> createCustomSeva(
    CustomSevaCreateRequestDto request,
  ) async {
    if (!FeatureFlags.imCustomSeva) {
      return _featureDisabled<SevaCatalogueItem>('Custom Seva creation');
    }
    await _delay();
    final item = SevaCatalogueItem(
      id: 'custom-${_nextId++}',
      name: request.name.trim(),
      capacityPerDay: request.capacity,
      isCustom: true,
      activeDates: request.dates,
      active: true,
    );
    _catalogue.add(item);
    return ImSuccess<SevaCatalogueItem>(item);
  }

  @override
  Future<ImResult<SevaCatalogueItem>> updateCustomSeva(
    String sevaId,
    CustomSevaUpdateRequestDto request,
  ) async {
    if (!FeatureFlags.imCustomSeva) {
      return _featureDisabled<SevaCatalogueItem>('Custom Seva update');
    }
    await _delay();
    final idx = _catalogue.indexWhere((c) => c.id == sevaId);
    if (idx == -1) {
      return _error<SevaCatalogueItem>(404, 'NOT_FOUND', 'Custom Seva not found.');
    }
    final existing = _catalogue[idx];
    final updated = SevaCatalogueItem(
      id: existing.id,
      name: request.name?.trim() ?? existing.name,
      description: existing.description,
      capacityPerDay: request.capacity ?? existing.capacityPerDay,
      isCustom: existing.isCustom,
      activeDates: request.dates ?? existing.activeDates,
      active: request.active ?? existing.active,
    );
    _catalogue[idx] = updated;
    return ImSuccess<SevaCatalogueItem>(updated);
  }

  @override
  Future<ImResult<ImAppointmentData?>> fetchCurrentAppointment({
    String? centreId,
  }) async {
    if (!FeatureFlags.imAppointments) {
      return const ImSuccess<ImAppointmentData?>(null);
    }
    await _delay();
    return ImSuccess<ImAppointmentData?>(
      _appointments
          .where((a) => a.status == ImAppointmentStatus.active)
          .firstOrNull,
    );
  }

  @override
  Future<ImResult<List<ImAppointmentData>>> fetchAppointmentHistory({
    String? centreId,
    int page = 0,
    int size = 50,
  }) async {
    if (!FeatureFlags.imAppointments) {
      return const ImSuccess<List<ImAppointmentData>>(<ImAppointmentData>[]);
    }
    await _delay();
    return ImSuccess<List<ImAppointmentData>>(
      List<ImAppointmentData>.unmodifiable(_appointments),
    );
  }

  @override
  Future<ImResult<ImAppointmentData>> appointIm(
    ImAppointmentCreateRequestDto request,
  ) async {
    if (!FeatureFlags.imAppointments) {
      return _featureDisabled<ImAppointmentData>('IM appointment creation');
    }
    await _delay();
    if (request.devoteeId == mockPreacherUserId) {
      return _error<ImAppointmentData>(
        409,
        'PREACHER_CANNOT_BE_IM',
        'A preacher account can never be appointed as IM.',
        title: 'Conflict',
      );
    }
    if (_appointments.any((a) => a.status == ImAppointmentStatus.active)) {
      return _error<ImAppointmentData>(
        409,
        'IM_ALREADY_ACTIVE',
        'The outgoing IM appointment must end before appointing a new IM.',
        title: 'Conflict',
      );
    }
    final appt = ImAppointmentData(
      id: 'appt-${_nextId++}',
      centreId: request.centreId,
      devoteeId: request.devoteeId,
      devoteeName: request.devoteeId,
      status: ImAppointmentStatus.active,
      startedAt: _clock().toUtc(),
    );
    _appointments.insert(0, appt);
    return ImSuccess<ImAppointmentData>(appt);
  }

  @override
  Future<ImResult<ImAppointmentData>> terminateAppointment(
    String appointmentId, {
    ImAppointmentTerminateRequestDto? request,
  }) async {
    if (!FeatureFlags.imAppointments) {
      return _featureDisabled<ImAppointmentData>('IM appointment termination');
    }
    await _delay();
    final idx = _appointments.indexWhere((a) => a.id == appointmentId);
    if (idx == -1) {
      return _error<ImAppointmentData>(
        404,
        'NOT_FOUND',
        'Appointment not found.',
      );
    }
    final existing = _appointments[idx];
    final ended = ImAppointmentData(
      id: existing.id,
      centreId: existing.centreId,
      devoteeId: existing.devoteeId,
      devoteeName: existing.devoteeName,
      status: ImAppointmentStatus.ended,
      startedAt: existing.startedAt,
      endedAt: _clock().toUtc(),
    );
    _appointments[idx] = ended;
    return ImSuccess<ImAppointmentData>(ended);
  }
}

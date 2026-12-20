import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/seva_models.dart';
import 'seva_dtos.dart';
import 'seva_repository.dart';

/// Deterministic mock seeded from the uploaded Seva Roster workbook
/// (`Format` / `14 to 20th Dec` sheets).
///
/// TODO: Replace seed catalogue and slots once Seva workbook details are
/// finalised in `openapi.yaml`.
class MockSevaRepository implements SevaRepository {
  MockSevaRepository({
    this.simulatedDelay = const Duration(milliseconds: 350),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seedData();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const String _mockDevoteeId = '00000000-0000-4000-8000-000000000001';
  static const String _mockDevoteeName = 'Mock Devotee';

  static const List<SevaCatalogueItem> _catalogue = <SevaCatalogueItem>[
    SevaCatalogueItem(
      id: 'seva-altar',
      name: 'Altar Cleaning',
      description: 'Daily altar preparation and cleaning',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-morning-offering',
      name: 'Morning Offering',
      description: 'Notification window: 5:00 AM – 10:00 AM IST',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-noon-offering',
      name: 'Noon Offering',
      description: 'Notification window: 11:00 AM – 3:00 PM IST',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-evening-offering',
      name: 'Evening Offering',
      description: 'Notification window: 5:00 PM – 9:00 PM IST',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-deity-plate',
      name: 'Deity Plate',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-book-reading',
      name: 'Book Reading',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-temple-hall',
      name: 'Temple Hall Morning',
      description: 'Capacity guidance: 1 devotee',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-prasadam-area',
      name: 'Prasadam Area Cleaning',
      description: 'Capacity guidance: 2 devotees',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-basin',
      name: 'Basin Cleaning',
      description: 'Available to all four groups',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-backside',
      name: 'Backside Area',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-outside',
      name: 'Outside Area (Sleeper Stand & Bike Parking)',
      description: 'Available to all four groups; max 2 times/week guidance',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-veg',
      name: 'Vegetables Purchasing',
      description: 'Max 1 time/week guidance',
      active: true,
    ),
  ];

  static const List<SevaSlot> _slots = <SevaSlot>[
    SevaSlot(
      id: 'slot-morning',
      name: 'Morning',
      startTime: '05:00',
      endTime: '10:00',
      capacity: 2,
      assignedCount: 1,
      active: true,
    ),
    SevaSlot(
      id: 'slot-noon',
      name: 'Noon',
      startTime: '11:00',
      endTime: '15:00',
      capacity: 2,
      assignedCount: 1,
      active: true,
    ),
    SevaSlot(
      id: 'slot-evening',
      name: 'Evening',
      startTime: '17:00',
      endTime: '21:00',
      capacity: 2,
      assignedCount: 0,
      active: true,
    ),
  ];

  final List<SevaRequest> _requests = <SevaRequest>[];
  final List<SevaAssignment> _assignments = <SevaAssignment>[];
  final List<SevaCompletion> _completions = <SevaCompletion>[];
  final List<SevaChangeRequest> _changeRequests = <SevaChangeRequest>[];
  int _seq = 100;

  void _seedData() {
    final today = AppDateTimeUtils.todayIstDate();
    final weekStart = AppDateTimeUtils.weekStartMonday(today);

    // Seed requests (including PENDING and ALTERNATIVE_SEVA_ASSIGNED).
    _requests.addAll(<SevaRequest>[
      SevaRequest(
        id: 'req-1',
        devoteeId: _mockDevoteeId,
        devoteeName: _mockDevoteeName,
        sevaId: 'seva-morning-offering',
        sevaName: 'Morning Offering',
        slotId: 'slot-morning',
        slotName: 'Morning',
        requestedDate: today.add(const Duration(days: 2)),
        status: SevaRequestStatus.pending,
        remarks: 'Available before morning class',
        createdAt: _clock().toUtc().subtract(const Duration(hours: 10)),
      ),
      SevaRequest(
        id: 'req-2',
        devoteeId: _mockDevoteeId,
        devoteeName: _mockDevoteeName,
        sevaId: 'seva-temple-hall',
        sevaName: 'Temple Hall Morning',
        slotId: 'slot-morning',
        slotName: 'Morning',
        requestedDate: weekStart.add(const Duration(days: 1)),
        status: SevaRequestStatus.alternativeSevaAssigned,
        remarks: 'Assigned Prasadam Area Cleaning instead',
        createdAt: _clock().toUtc().subtract(const Duration(days: 2)),
      ),
    ]);

    // Seed own assignments + weekly roster entries.
    _assignments.addAll(<SevaAssignment>[
      SevaAssignment(
        id: 'asg-1',
        devoteeId: _mockDevoteeId,
        devoteeName: _mockDevoteeName,
        sevaId: 'seva-morning-offering',
        sevaName: 'Morning Offering',
        assignmentDate: today,
        slot: _slots[0],
        status: SevaAssignmentStatus.assigned,
      ),
      SevaAssignment(
        id: 'asg-2',
        devoteeId: _mockDevoteeId,
        devoteeName: _mockDevoteeName,
        sevaId: 'seva-prasadam-area',
        sevaName: 'Prasadam Area Cleaning',
        assignmentDate: weekStart.add(const Duration(days: 1)),
        slot: _slots[2],
        status: SevaAssignmentStatus.assigned,
      ),
      SevaAssignment(
        id: 'asg-3',
        devoteeId: _mockDevoteeId,
        devoteeName: _mockDevoteeName,
        sevaId: 'seva-noon-offering',
        sevaName: 'Noon Offering',
        assignmentDate: weekStart.subtract(const Duration(days: 2)),
        slot: _slots[1],
        status: SevaAssignmentStatus.rejected,
      ),
      SevaAssignment(
        id: 'asg-4',
        devoteeId: 'u-other-1',
        devoteeName: 'Dhruv Pr',
        sevaId: 'seva-altar',
        sevaName: 'Altar Cleaning',
        assignmentDate: weekStart,
        slot: _slots[0],
        status: SevaAssignmentStatus.verified,
      ),
      SevaAssignment(
        id: 'asg-5',
        devoteeId: 'u-other-2',
        devoteeName: 'Shravan Pr',
        sevaId: 'seva-evening-offering',
        sevaName: 'Evening Offering',
        assignmentDate: weekStart,
        slot: _slots[2],
        status: SevaAssignmentStatus.verified,
      ),
      SevaAssignment(
        id: 'asg-6',
        devoteeId: 'u-other-3',
        devoteeName: 'Utkarsh Pr',
        sevaId: 'seva-deity-plate',
        sevaName: 'Deity Plate',
        assignmentDate: weekStart.add(const Duration(days: 2)),
        slot: _slots[1],
        status: SevaAssignmentStatus.assigned,
      ),
    ]);

    _completions.addAll(<SevaCompletion>[
      SevaCompletion(
        id: 'cmp-1',
        assignmentId: 'asg-3',
        completed: true,
        reportedAt: _clock().toUtc().subtract(const Duration(days: 2)),
        verificationStatus: SevaVerificationStatus.rejected,
        remarks: 'Completed noon offering',
        rejectionReason:
            'Offering was reported late after kitchen handover — please confirm timing with IM.',
      ),
      SevaCompletion(
        id: 'cmp-2',
        assignmentId: 'asg-old-1',
        completed: true,
        reportedAt: _clock().toUtc().subtract(const Duration(days: 6)),
        verificationStatus: SevaVerificationStatus.verified,
        remarks: 'Done on time',
      ),
      SevaCompletion(
        id: 'cmp-3',
        assignmentId: 'asg-old-2',
        completed: true,
        reportedAt: _clock().toUtc().subtract(const Duration(days: 8)),
        verificationStatus: SevaVerificationStatus.lateVerified,
        remarks: 'Reported next morning',
      ),
    ]);
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  @override
  Future<SevaResult<List<SevaCatalogueItem>>> fetchCatalogue() async {
    await _delay();
    return const SevaSuccess<List<SevaCatalogueItem>>(_catalogue);
  }

  @override
  Future<SevaResult<List<SevaSlot>>> fetchSlots({
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    await _delay();
    return const SevaSuccess<List<SevaSlot>>(_slots);
  }

  @override
  Future<SevaResult<SevaRequest>> createRequest(
    SevaRequestCreateDto request,
  ) async {
    await _delay();
    final seva = _catalogue.where((s) => s.id == request.sevaId).firstOrNull;
    final slot = _slots.where((s) => s.id == request.slotId).firstOrNull;

    final created = SevaRequest(
      id: 'req-${_seq++}',
      devoteeId: _mockDevoteeId,
      devoteeName: _mockDevoteeName,
      sevaId: request.sevaId,
      sevaName: seva?.name ?? 'Seva',
      slotId: request.slotId,
      slotName: slot?.name ?? 'Slot',
      requestedDate: request.requestedDate,
      status: SevaRequestStatus.pending,
      remarks: request.remarks,
      createdAt: _clock().toUtc(),
    );
    _requests.insert(0, created);
    return SevaSuccess<SevaRequest>(created);
  }

  @override
  Future<SevaResult<List<SevaRequest>>> fetchMyRequests() async {
    await _delay();
    return SevaSuccess<List<SevaRequest>>(List<SevaRequest>.unmodifiable(_requests));
  }

  @override
  Future<SevaResult<SevaRequest>> updateRequest(
    String requestId,
    SevaRequestUpdateDto request,
  ) async {
    await _delay();
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return SevaError<SevaRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva request not found.',
          ),
        ),
      );
    }

    final existing = _requests[idx];
    if (!existing.canModify) {
      return SevaError<SevaRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Only pending requests can be edited.',
          ),
        ),
      );
    }

    final nextSevaId = request.sevaId ?? existing.sevaId;
    final nextSlotId = request.slotId ?? existing.slotId;
    final seva = _catalogue.where((s) => s.id == nextSevaId).firstOrNull;
    final slot = _slots.where((s) => s.id == nextSlotId).firstOrNull;

    final updated = SevaRequest(
      id: existing.id,
      devoteeId: existing.devoteeId,
      devoteeName: existing.devoteeName,
      sevaId: nextSevaId,
      sevaName: seva?.name ?? existing.sevaName,
      slotId: nextSlotId,
      slotName: slot?.name ?? existing.slotName,
      requestedDate: request.requestedDate ?? existing.requestedDate,
      status: existing.status,
      remarks: request.remarks ?? existing.remarks,
      createdAt: existing.createdAt,
    );
    _requests[idx] = updated;
    return SevaSuccess<SevaRequest>(updated);
  }

  @override
  Future<SevaResult<void>> withdrawRequest(String requestId) async {
    await _delay();
    final idx = _requests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return SevaError<void>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva request not found.',
          ),
        ),
      );
    }
    final existing = _requests[idx];
    if (!existing.canModify) {
      return SevaError<void>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Only pending requests can be withdrawn.',
          ),
        ),
      );
    }
    _requests[idx] = SevaRequest(
      id: existing.id,
      devoteeId: existing.devoteeId,
      devoteeName: existing.devoteeName,
      sevaId: existing.sevaId,
      sevaName: existing.sevaName,
      slotId: existing.slotId,
      slotName: existing.slotName,
      requestedDate: existing.requestedDate,
      status: SevaRequestStatus.withdrawn,
      remarks: existing.remarks,
      createdAt: existing.createdAt,
    );
    return const SevaSuccess<void>(null);
  }

  @override
  Future<SevaResult<WeeklySevaRoster>> fetchWeeklyRoster(
    DateTime weekStartDate,
  ) async {
    await _delay();
    final start = AppDateTimeUtils.weekStartMonday(weekStartDate);
    final end = start.add(const Duration(days: 6));
    final list = _assignments
        .where(
          (a) =>
              !a.assignmentDate.isBefore(start) &&
              !a.assignmentDate.isAfter(end),
        )
        .toList()
      ..sort((a, b) => a.assignmentDate.compareTo(b.assignmentDate));

    return SevaSuccess<WeeklySevaRoster>(
      WeeklySevaRoster(
        weekStartDate: start,
        weekEndDate: end,
        assignments: list,
      ),
    );
  }

  @override
  Future<SevaResult<List<SevaAssignment>>> fetchMyAssignments() async {
    await _delay();
    final mine = _assignments
        .where((a) => a.devoteeId == _mockDevoteeId)
        .toList(growable: false);
    return SevaSuccess<List<SevaAssignment>>(mine);
  }

  @override
  Future<SevaResult<SevaChangeRequest>> createChangeRequest(
    String assignmentId,
    SevaAssignmentChangeRequestCreateDto request,
  ) async {
    await _delay();
    if (request.reason.trim().length < 3) {
      return SevaError<SevaChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Please provide a reason (at least 3 characters).',
            errors: <FieldError>[
              FieldError(
                field: 'reason',
                message: 'Reason must be at least 3 characters.',
              ),
            ],
          ),
        ),
      );
    }
    final created = SevaChangeRequest(
      id: 'chg-${_seq++}',
      assignmentId: assignmentId,
      devoteeId: _mockDevoteeId,
      requestedSlotId: request.requestedSlotId,
      requestedDate: request.requestedDate,
      status: 'PENDING',
      reason: request.reason.trim(),
      createdAt: _clock().toUtc(),
    );
    _changeRequests.insert(0, created);
    return SevaSuccess<SevaChangeRequest>(created);
  }

  @override
  Future<SevaResult<SevaCompletion>> reportCompletion(
    String assignmentId,
    SevaCompletionReportRequestDto request,
  ) async {
    await _delay();
    final nowUtc = _clock().toUtc();
    final idx = _assignments.indexWhere((a) => a.id == assignmentId);
    final isLate = idx != -1 &&
        AppDateTimeUtils.todayIstDate().isAfter(
          AppDateTimeUtils.weekEndSunday(_assignments[idx].assignmentDate),
        );

    final completion = SevaCompletion(
      id: 'cmp-${_seq++}',
      assignmentId: assignmentId,
      completed: request.completed,
      reportedAt: nowUtc,
      verificationStatus: isLate
          ? SevaVerificationStatus.lateAwaitingVerification
          : SevaVerificationStatus.awaitingVerification,
      remarks: request.remarks,
    );
    _completions.insert(0, completion);

    if (idx != -1) {
      final old = _assignments[idx];
      _assignments[idx] = SevaAssignment(
        id: old.id,
        devoteeId: old.devoteeId,
        devoteeName: old.devoteeName,
        sevaId: old.sevaId,
        sevaName: old.sevaName,
        assignmentDate: old.assignmentDate,
        slot: old.slot,
        status: SevaAssignmentStatus.completedReported,
      );
    }

    return SevaSuccess<SevaCompletion>(completion);
  }

  @override
  Future<SevaResult<List<SevaCompletion>>> fetchMyCompletions() async {
    await _delay();
    return SevaSuccess<List<SevaCompletion>>(
      List<SevaCompletion>.unmodifiable(_completions),
    );
  }
}

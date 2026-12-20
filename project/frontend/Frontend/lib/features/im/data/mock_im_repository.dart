import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../shared/models/decision_request.dart';
import '../../seva/domain/seva_models.dart';
import '../domain/im_models.dart';
import 'im_dtos.dart';
import 'im_repository.dart';

/// Deterministic mock for IM Seva Management strictly matching `openapi.yaml` (v0.2.0).
class MockImRepository implements ImRepository {
  MockImRepository({
    this.simulatedDelay = const Duration(milliseconds: 300),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seed();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  static const String _centreId = 'centre-ggd';
  static const String mockImUserId = '00000000-0000-4000-8000-000000000003';

  static const List<SevaCatalogueItem> catalogue = <SevaCatalogueItem>[
    SevaCatalogueItem(
      id: 'seva-morning-offering',
      name: 'Morning Offering',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-noon-offering',
      name: 'Noon Offering',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-evening-offering',
      name: 'Evening Offering',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-temple-hall',
      name: 'Temple Hall Morning',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-prasadam-area',
      name: 'Prasadam Area Cleaning',
      active: true,
    ),
    SevaCatalogueItem(
      id: 'seva-outside',
      name: 'Outside Area Cleaning',
      active: true,
    ),
  ];

  final List<SevaSlot> _slots = <SevaSlot>[];
  final List<SevaRequest> _requests = <SevaRequest>[];
  final List<SevaAssignment> _assignments = <SevaAssignment>[];
  final List<SevaCompletion> _completions = <SevaCompletion>[];
  final List<SevaChangeRequest> _changeRequests = <SevaChangeRequest>[];
  late ImAppointmentData _currentAppointment;
  final List<ImAppointmentData> _appointmentHistory = <ImAppointmentData>[];
  int _seq = 100;

  void _seed() {
    final now = _clock().toUtc();
    final today = AppDateTimeUtils.todayIstDate();

    _slots.addAll(const <SevaSlot>[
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
        assignedCount: 2,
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
    ]);

    _requests.addAll(<SevaRequest>[
      SevaRequest(
        id: 'ireq-1',
        devoteeId: 'u-dev-1',
        devoteeName: 'Arjuna Das',
        sevaId: 'seva-morning-offering',
        sevaName: 'Morning Offering',
        slotId: 'slot-morning',
        slotName: 'Morning',
        requestedDate: today.add(const Duration(days: 1)),
        status: SevaRequestStatus.pending,
        remarks: 'Available after Mangala Arati',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      SevaRequest(
        id: 'ireq-2',
        devoteeId: 'u-dev-2',
        devoteeName: 'Dhruv Pr',
        sevaId: 'seva-temple-hall',
        sevaName: 'Temple Hall Morning',
        slotId: 'slot-evening',
        slotName: 'Evening',
        requestedDate: today.add(const Duration(days: 2)),
        status: SevaRequestStatus.pending,
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
    ]);

    _completions.addAll(<SevaCompletion>[
      SevaCompletion(
        id: 'icmp-1',
        assignmentId: 'iasg-1',
        completed: true,
        reportedAt: now.subtract(const Duration(hours: 3)),
        verificationStatus: SevaVerificationStatus.awaitingVerification,
        remarks: 'Completed morning offering cleanly',
      ),
      SevaCompletion(
        id: 'icmp-2',
        assignmentId: 'iasg-2',
        completed: true,
        reportedAt: now.subtract(const Duration(hours: 12)),
        verificationStatus: SevaVerificationStatus.lateAwaitingVerification,
        remarks: 'Reported next morning after travel',
      ),
    ]);

    _changeRequests.add(
      SevaChangeRequest(
        id: 'ichg-1',
        assignmentId: 'iasg-3',
        devoteeId: 'u-dev-3',
        requestedSlotId: 'slot-evening',
        requestedDate: today.add(const Duration(days: 3)),
        status: 'PENDING',
        reason: 'University exam during morning slot',
        createdAt: now.subtract(const Duration(hours: 9)),
      ),
    );

    _currentAppointment = ImAppointmentData(
      id: 'appt-current',
      centreId: _centreId,
      devoteeId: mockImUserId,
      devoteeName: 'Mock IM',
      status: ImAppointmentStatus.active,
      startedAt: now.subtract(const Duration(days: 60)),
    );

    _appointmentHistory.addAll(<ImAppointmentData>[
      _currentAppointment,
      ImAppointmentData(
        id: 'appt-prev',
        centreId: _centreId,
        devoteeId: 'u-old-im',
        devoteeName: 'HG Sankarsana Pr',
        status: ImAppointmentStatus.ended,
        startedAt: now.subtract(const Duration(days: 240)),
        endedAt: now.subtract(const Duration(days: 61)),
      ),
    ]);
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  ImError<T>? _validateDecision<T>(DecisionRequestDto decision) {
    if (decision.decision == DecisionAction.reject &&
        (decision.reason?.trim().length ?? 0) < 3) {
      return ImError<T>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'A rejection reason (minimum 3 characters) is required.',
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
    return null;
  }

  List<SevaShortageItem> _computeShortages() {
    final today = AppDateTimeUtils.todayIstDate();
    final items = <SevaShortageItem>[];
    for (final slot in _slots) {
      if (!slot.active || slot.capacity == null) continue;
      final assigned = slot.assignedCount ?? 0;
      final shortage = slot.capacity! - assigned;
      if (shortage > 0) {
        items.add(
          SevaShortageItem(
            sevaId: 'seva-${slot.id}',
            sevaName: '${slot.name} Roster Slot',
            slot: slot,
            date: today,
            requiredCount: slot.capacity!,
            assignedCount: assigned,
            shortageCount: shortage,
          ),
        );
      }
    }
    return items;
  }

  @override
  Future<ImResult<ImDashboardData>> fetchDashboard() async {
    await _delay();
    return ImSuccess<ImDashboardData>(
      ImDashboardData(
        centreId: _centreId,
        pendingRequestsCount: _requests
            .where((r) => r.status == SevaRequestStatus.pending)
            .length,
        pendingCompletionsCount: _completions.length,
        pendingChangeRequestsCount:
            _changeRequests.where((c) => c.status == 'PENDING').length,
        activeShortagesCount: _computeShortages().length,
      ),
    );
  }

  @override
  Future<ImResult<List<SevaRequest>>> fetchRequests({String? status}) async {
    await _delay();
    final list = status == null
        ? _requests
        : _requests.where((r) => r.status.apiValue == status).toList();
    return ImSuccess<List<SevaRequest>>(List<SevaRequest>.unmodifiable(list));
  }

  @override
  Future<ImResult<SevaAssignment>> createAssignment(
    SevaAssignmentCreateRequestDto request,
  ) async {
    await _delay();
    if (request.devoteeId == mockImUserId) {
      return ImError<SevaAssignment>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Active IM accounts are exempt and cannot be assigned Seva.',
          ),
        ),
      );
    }

    final slotIdx = _slots.indexWhere((s) => s.id == request.slotId);
    final slot = slotIdx != -1 ? _slots[slotIdx] : _slots.first;
    final seva = catalogue.where((c) => c.id == request.sevaId).firstOrNull;
    var devoteeName = 'Assigned Devotee';

    if (request.requestId != null) {
      final reqIdx = _requests.indexWhere((r) => r.id == request.requestId);
      if (reqIdx != -1) {
        final req = _requests[reqIdx];
        devoteeName = req.devoteeName;
        final isAlternative =
            req.sevaId != request.sevaId || req.slotId != request.slotId;
        _requests[reqIdx] = SevaRequest(
          id: req.id,
          devoteeId: req.devoteeId,
          devoteeName: req.devoteeName,
          sevaId: req.sevaId,
          sevaName: req.sevaName,
          slotId: req.slotId,
          slotName: req.slotName,
          requestedDate: req.requestedDate,
          status: isAlternative
              ? SevaRequestStatus.alternativeSevaAssigned
              : SevaRequestStatus.assigned,
          remarks: req.remarks,
          createdAt: req.createdAt,
        );
      }
    }

    if (slotIdx != -1) {
      final current = _slots[slotIdx];
      _slots[slotIdx] = SevaSlot(
        id: current.id,
        name: current.name,
        startTime: current.startTime,
        endTime: current.endTime,
        capacity: current.capacity,
        assignedCount: (current.assignedCount ?? 0) + 1,
        active: current.active,
      );
    }

    final created = SevaAssignment(
      id: 'iasg-${_seq++}',
      devoteeId: request.devoteeId,
      devoteeName: devoteeName,
      sevaId: request.sevaId,
      sevaName: seva?.name ?? 'Seva',
      assignmentDate: request.assignmentDate,
      slot: slot,
      status: SevaAssignmentStatus.assigned,
    );
    _assignments.insert(0, created);
    return ImSuccess<SevaAssignment>(created);
  }

  @override
  Future<ImResult<SevaAssignment>> updateAssignment(
    String assignmentId,
    SevaAssignmentUpdateRequestDto request,
  ) async {
    await _delay();
    final idx = _assignments.indexWhere((a) => a.id == assignmentId);
    if (idx == -1) {
      return ImError<SevaAssignment>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva assignment not found.',
          ),
        ),
      );
    }
    final old = _assignments[idx];
    final updated = SevaAssignment(
      id: old.id,
      devoteeId: request.devoteeId ?? old.devoteeId,
      devoteeName: old.devoteeName,
      sevaId: old.sevaId,
      sevaName: old.sevaName,
      assignmentDate: request.assignmentDate ?? old.assignmentDate,
      slot: old.slot,
      status: request.status == 'CANCELLED'
          ? SevaAssignmentStatus.cancelled
          : old.status,
    );
    _assignments[idx] = updated;
    return ImSuccess<SevaAssignment>(updated);
  }

  @override
  Future<ImResult<List<SevaSlot>>> fetchSlots() async {
    await _delay();
    return ImSuccess<List<SevaSlot>>(List<SevaSlot>.unmodifiable(_slots));
  }

  @override
  Future<ImResult<SevaSlot>> updateSlot(
    String slotId,
    SevaSlotUpdateRequestDto request,
  ) async {
    await _delay();
    final idx = _slots.indexWhere((s) => s.id == slotId);
    if (idx == -1) {
      return ImError<SevaSlot>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Seva slot not found.',
          ),
        ),
      );
    }
    if (request.capacity != null && request.capacity! < 0) {
      return ImError<SevaSlot>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: 'Slot capacity cannot be negative.',
            errors: <FieldError>[
              FieldError(
                field: 'capacity',
                message: 'Capacity must be 0 or greater.',
              ),
            ],
          ),
        ),
      );
    }

    final old = _slots[idx];
    final updated = SevaSlot(
      id: old.id,
      name: old.name,
      startTime: old.startTime,
      endTime: old.endTime,
      capacity: request.capacity ?? old.capacity,
      assignedCount: old.assignedCount,
      active: request.active ?? old.active,
    );
    _slots[idx] = updated;
    return ImSuccess<SevaSlot>(updated);
  }

  @override
  Future<ImResult<List<SevaCompletion>>> fetchPendingCompletions() async {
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
    final validationErr = _validateDecision<SevaCompletion>(decision);
    if (validationErr != null) return validationErr;

    final idx = _completions.indexWhere((c) => c.id == completionId);
    if (idx == -1) {
      return ImError<SevaCompletion>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This completion report has already been reviewed.',
          ),
        ),
      );
    }
    final removed = _completions.removeAt(idx);
    final isLate = removed.verificationStatus ==
        SevaVerificationStatus.lateAwaitingVerification;
    final nextStatus = decision.decision == DecisionAction.approve
        ? (isLate
            ? SevaVerificationStatus.lateVerified
            : SevaVerificationStatus.verified)
        : (isLate
            ? SevaVerificationStatus.lateRejected
            : SevaVerificationStatus.rejected);

    return ImSuccess<SevaCompletion>(
      SevaCompletion(
        id: removed.id,
        assignmentId: removed.assignmentId,
        completed: removed.completed,
        reportedAt: removed.reportedAt,
        verificationStatus: nextStatus,
        remarks: removed.remarks,
        rejectionReason: decision.decision == DecisionAction.reject
            ? decision.reason?.trim()
            : null,
      ),
    );
  }

  @override
  Future<ImResult<List<SevaChangeRequest>>> fetchChangeRequests() async {
    await _delay();
    return ImSuccess<List<SevaChangeRequest>>(
      List<SevaChangeRequest>.unmodifiable(_changeRequests),
    );
  }

  @override
  Future<ImResult<SevaChangeRequest>> decideChangeRequest(
    String changeRequestId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    final validationErr = _validateDecision<SevaChangeRequest>(decision);
    if (validationErr != null) return validationErr;

    final idx = _changeRequests.indexWhere((c) => c.id == changeRequestId);
    if (idx == -1) {
      return ImError<SevaChangeRequest>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Change request not found or already resolved.',
          ),
        ),
      );
    }
    final old = _changeRequests[idx];
    final updated = SevaChangeRequest(
      id: old.id,
      assignmentId: old.assignmentId,
      devoteeId: old.devoteeId,
      requestedSlotId: old.requestedSlotId,
      requestedDate: old.requestedDate,
      status: decision.decision == DecisionAction.approve
          ? 'APPROVED'
          : 'REJECTED',
      reason: old.reason,
      decisionReason: decision.reason?.trim(),
      createdAt: old.createdAt,
    );
    _changeRequests[idx] = updated;
    return ImSuccess<SevaChangeRequest>(updated);
  }

  @override
  Future<ImResult<List<SevaShortageItem>>> fetchShortages() async {
    await _delay();
    return ImSuccess<List<SevaShortageItem>>(_computeShortages());
  }

  @override
  Future<ImResult<ImAppointmentData>> fetchCurrentAppointment() async {
    await _delay();
    return ImSuccess<ImAppointmentData>(_currentAppointment);
  }

  @override
  Future<ImResult<List<ImAppointmentData>>> fetchAppointmentHistory() async {
    await _delay();
    return ImSuccess<List<ImAppointmentData>>(
      List<ImAppointmentData>.unmodifiable(_appointmentHistory),
    );
  }
}

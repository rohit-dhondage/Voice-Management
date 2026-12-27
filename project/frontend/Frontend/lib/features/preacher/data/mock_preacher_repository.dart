import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/session/session_models.dart';
import '../../../shared/models/decision_request.dart';
import '../../centres/domain/centre_models.dart';
import '../../groups/domain/group_models.dart';
import '../../sadhana/domain/sadhana_models.dart';
import '../../seva/domain/seva_models.dart';
import '../../users/domain/user_models.dart';
import '../domain/preacher_models.dart';
import 'preacher_dtos.dart';
import 'preacher_repository.dart';

/// Deterministic mock for Preacher v0.4.0 dashboard, deduplicated monitoring
/// scope (`GET /preacher/devotees`), account suspend/reactivate, direct
/// residence-status updates, pending registrations, workflow requests, and
/// flag-gated preacher onboarding.
class MockPreacherRepository implements PreacherRepository {
  MockPreacherRepository({
    this.simulatedDelay = const Duration(milliseconds: 250),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seed();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  final List<DevoteeSummary> _counselees = <DevoteeSummary>[];
  final List<DevoteeSummary> _centreResidents = <DevoteeSummary>[];
  final List<MonitoredDevoteeItem> _devotees = <MonitoredDevoteeItem>[];
  final List<PreacherRegistrationItem> _pendingRegistrations =
      <PreacherRegistrationItem>[];
  final List<PreacherRequestItem> _pendingRequests = <PreacherRequestItem>[];
  final List<PreacherRegistrationItem> _pendingOnboarding =
      <PreacherRegistrationItem>[];
  final List<ResidenceStatusChangeItem> _pendingResidenceRequests =
      <ResidenceStatusChangeItem>[];

  static const Map<String, String> _groupNamesById = <String, String>{
    'grp-nakula': 'Nakula',
    'grp-arjuna': 'Arjuna',
    'grp-bhima': 'Bhima',
    'grp-yudhishtir': 'Yudhishtir',
  };

  void _seed() {
    final now = _clock().toUtc();

    // u-shared-1 and u-shared-2 appear in both counselees & centre-residents
    // intentionally to verify SRS 3.2 deduplication (4 unique devotees).
    _counselees.addAll(const <DevoteeSummary>[
      DevoteeSummary(
        id: 'u-shared-1',
        uniqueId: 'GGD-00012',
        fullName: 'Arjuna Das',
        centreName: 'GGD VOICE',
        groupName: 'Arjuna',
        residenceStatus: ResidenceStatus.activeResident,
      ),
      DevoteeSummary(
        id: 'u-shared-2',
        uniqueId: 'GGD-00018',
        fullName: 'Dhruv Pr',
        centreName: 'GGD VOICE',
        groupName: 'Bhima',
        residenceStatus: ResidenceStatus.activeResident,
      ),
      DevoteeSummary(
        id: 'u-ext-1',
        uniqueId: 'NYC-00004',
        fullName: 'Govinda Das',
        centreName: 'Narhe Youth Center',
        groupName: 'Nakula',
        residenceStatus: ResidenceStatus.nonResident,
      ),
    ]);

    _centreResidents.addAll(const <DevoteeSummary>[
      DevoteeSummary(
        id: 'u-shared-1',
        uniqueId: 'GGD-00012',
        fullName: 'Arjuna Das',
        centreName: 'GGD VOICE',
        groupName: 'Arjuna',
        residenceStatus: ResidenceStatus.activeResident,
      ),
      DevoteeSummary(
        id: 'u-shared-2',
        uniqueId: 'GGD-00018',
        fullName: 'Dhruv Pr',
        centreName: 'GGD VOICE',
        groupName: 'Bhima',
        residenceStatus: ResidenceStatus.activeResident,
      ),
      DevoteeSummary(
        id: 'u-res-1',
        uniqueId: 'GGD-00025',
        fullName: 'Shravan Pr',
        centreName: 'GGD VOICE',
        groupName: 'Yudhishtir',
        residenceStatus: ResidenceStatus.activeResident,
      ),
    ]);

    _devotees.addAll(const <MonitoredDevoteeItem>[
      MonitoredDevoteeItem(
        id: 'u-shared-1',
        uniqueId: 'GGD-00012',
        fullName: 'Arjuna Das',
        centreName: 'GGD VOICE',
        groupName: 'Arjuna',
        residenceStatus: ResidenceStatus.activeResident,
        accountStatus: AccountStatus.active,
        relationship: DevoteeRelationship.both,
      ),
      MonitoredDevoteeItem(
        id: 'u-shared-2',
        uniqueId: 'GGD-00018',
        fullName: 'Dhruv Pr',
        centreName: 'GGD VOICE',
        groupName: 'Bhima',
        residenceStatus: ResidenceStatus.activeResident,
        accountStatus: AccountStatus.active,
        relationship: DevoteeRelationship.both,
      ),
      MonitoredDevoteeItem(
        id: 'u-ext-1',
        uniqueId: 'NYC-00004',
        fullName: 'Govinda Das',
        centreName: 'Narhe Youth Center',
        groupName: 'Nakula',
        residenceStatus: ResidenceStatus.nonResident,
        accountStatus: AccountStatus.active,
        relationship: DevoteeRelationship.counselee,
      ),
      MonitoredDevoteeItem(
        id: 'u-res-1',
        uniqueId: 'GGD-00025',
        fullName: 'Shravan Pr',
        centreName: 'GGD VOICE',
        groupName: 'Yudhishtir',
        residenceStatus: ResidenceStatus.activeResident,
        accountStatus: AccountStatus.active,
        relationship: DevoteeRelationship.resident,
      ),
    ]);

    _pendingRegistrations.addAll(<PreacherRegistrationItem>[
      PreacherRegistrationItem(
        id: 'reg-1',
        fullName: 'Rohan Sharma',
        email: 'rohan@example.com',
        centreId: 'centre-ggd',
        centreName: 'GGD VOICE',
        groupId: 'grp-nakula',
        residenceStatus: ResidenceStatus.activeResident,
        status: 'PENDING',
        submittedAt: now.subtract(const Duration(hours: 6)),
      ),
      PreacherRegistrationItem(
        id: 'reg-2',
        fullName: 'Siddharth Kulkarni',
        email: 'siddharth@example.com',
        centreId: 'centre-ggd',
        centreName: 'GGD VOICE',
        groupId: 'grp-nakula',
        residenceStatus: ResidenceStatus.nonResident,
        status: 'PENDING',
        submittedAt: now.subtract(const Duration(days: 1)),
      ),
    ]);

    _pendingRequests.addAll(<PreacherRequestItem>[
      PreacherRequestItem(
        id: 'prq-1',
        requestType: 'COUNSELLOR_CHANGE',
        requesterId: 'u-ext-1',
        requesterName: 'Govinda Das',
        status: 'PENDING',
        createdAt: now.subtract(const Duration(hours: 14)),
      ),
      PreacherRequestItem(
        id: 'prq-2',
        requestType: 'CENTRE_TRANSFER',
        requesterId: 'u-shared-1',
        requesterName: 'Arjuna Das',
        status: 'PENDING',
        createdAt: now.subtract(const Duration(days: 1, hours: 3)),
      ),
    ]);

    _pendingOnboarding.add(
      PreacherRegistrationItem(
        id: 'onb-1',
        fullName: 'HG Nityananda Pr',
        email: 'nityananda@example.com',
        centreId: 'centre-ggd',
        centreName: 'GGD VOICE',
        status: 'PENDING',
        submittedAt: now.subtract(const Duration(days: 2)),
        isPreacherOnboarding: true,
      ),
    );

    _pendingResidenceRequests.add(
      ResidenceStatusChangeItem(
        id: 'rsr-1',
        userId: 'u-ext-1',
        previousStatus: ResidenceStatus.nonResident,
        requestedStatus: ResidenceStatus.activeResident,
        status: 'PENDING',
        reason: 'Shifting into VOICE hostel next week',
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
    );
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  bool _matchesGroup(String? itemGroupName, String? groupId) {
    if (groupId == null || groupId.isEmpty) return true;
    final targetName = _groupNamesById[groupId] ?? groupId;
    return (itemGroupName ?? '').toLowerCase() == targetName.toLowerCase();
  }

  bool _matchesSearch(String name, String uniqueId, String? search) {
    final query = search?.trim().toLowerCase() ?? '';
    if (query.isEmpty) return true;
    return name.toLowerCase().contains(query) ||
        uniqueId.toLowerCase().contains(query);
  }

  PreacherError<T>? _validateReason<T>(String? reason, String errorMessage) {
    final trimmed = reason?.trim() ?? '';
    if (trimmed.length < 3) {
      return PreacherError<T>(
        AppFailure.fromProblemDetail(
          ProblemDetail(
            type: 'about:blank',
            title: 'Validation Failed',
            status: 400,
            detail: errorMessage,
            errors: const <FieldError>[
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

  PreacherError<T>? _validateDecision<T>(DecisionRequestDto decision) {
    if (decision.decision == DecisionAction.reject) {
      return _validateReason<T>(
        decision.reason,
        'A rejection reason (at least 3 characters) is required.',
      );
    }
    return null;
  }

  ApiUserProfile _toUserProfile(MonitoredDevoteeItem item) {
    return ApiUserProfile(
      id: item.id,
      uniqueId: item.uniqueId,
      fullName: item.fullName,
      mobileNumber: '+919876543210',
      role: 'DEVOTEE',
      centre: CentreSummary(id: 'centre-ggd', name: item.centreName),
      group: item.groupName == null
          ? null
          : GroupSummary(
              id: 'grp-${item.groupName!.toLowerCase()}',
              name: item.groupName!,
            ),
      residenceStatus: item.residenceStatus.apiValue,
      accountStatus: item.accountStatus.apiValue,
      createdAt: DateTime.utc(2026, 6, 1),
    );
  }

  @override
  Future<PreacherResult<PreacherDashboardData>> fetchDashboard() async {
    await _delay();
    return PreacherSuccess<PreacherDashboardData>(
      PreacherDashboardData(
        counseleeCount: _counselees.length,
        centreResidentCount: _centreResidents.length,
        pendingRegistrationsCount: _pendingRegistrations.length,
        pendingRequestsCount: _pendingRequests.length,
      ),
    );
  }

  @override
  Future<PreacherResult<List<DevoteeSummary>>> fetchCounselees({
    String? groupId,
    String? search,
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    final filtered = _counselees
        .where(
          (d) =>
              _matchesGroup(d.groupName, groupId) &&
              _matchesSearch(d.fullName, d.uniqueId, search),
        )
        .toList(growable: false);
    return PreacherSuccess<List<DevoteeSummary>>(filtered);
  }

  @override
  Future<PreacherResult<List<DevoteeSummary>>> fetchCentreResidents({
    String? groupId,
    String? search,
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    final filtered = _centreResidents
        .where(
          (d) =>
              _matchesGroup(d.groupName, groupId) &&
              _matchesSearch(d.fullName, d.uniqueId, search),
        )
        .toList(growable: false);
    return PreacherSuccess<List<DevoteeSummary>>(filtered);
  }

  @override
  Future<PreacherResult<List<MonitoredDevoteeItem>>> fetchMonitoredDevotees({
    String? groupId,
    DevoteeRelationship? relationship,
    String? search,
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    final filtered = _devotees.where((d) {
      final matchesRel = switch (relationship) {
        null => true,
        DevoteeRelationship.counselee => d.isCounselee,
        DevoteeRelationship.resident => d.isCentreResident,
        DevoteeRelationship.both => d.relationship == DevoteeRelationship.both,
      };
      return matchesRel &&
          _matchesGroup(d.groupName, groupId) &&
          _matchesSearch(d.fullName, d.uniqueId, search);
    }).toList()
      ..sort((a, b) => a.fullName.compareTo(b.fullName));
    return PreacherSuccess<List<MonitoredDevoteeItem>>(
      List<MonitoredDevoteeItem>.unmodifiable(filtered),
    );
  }

  @override
  Future<PreacherResult<ApiUserProfile>> suspendDevotee(
    String devoteeId,
    SuspendDevoteeRequestDto request,
  ) async {
    await _delay();
    final err = _validateReason<ApiUserProfile>(
      request.reason,
      'A suspension reason (at least 3 characters) is required.',
    );
    if (err != null) return err;

    final idx = _devotees.indexWhere((d) => d.id == devoteeId);
    if (idx == -1) {
      return PreacherError<ApiUserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Devotee not found in your authorised centre.',
          ),
        ),
      );
    }
    final updated = _devotees[idx].copyWith(
      accountStatus: AccountStatus.suspended,
    );
    _devotees[idx] = updated;
    return PreacherSuccess<ApiUserProfile>(_toUserProfile(updated));
  }

  @override
  Future<PreacherResult<ApiUserProfile>> reactivateDevotee(
    String devoteeId,
  ) async {
    await _delay();
    final idx = _devotees.indexWhere((d) => d.id == devoteeId);
    if (idx == -1) {
      return PreacherError<ApiUserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Devotee not found in your authorised centre.',
          ),
        ),
      );
    }
    if (!_devotees[idx].isSuspended) {
      return PreacherError<ApiUserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'Only suspended devotee accounts can be reactivated.',
          ),
        ),
      );
    }
    final updated = _devotees[idx].copyWith(
      accountStatus: AccountStatus.active,
    );
    _devotees[idx] = updated;
    return PreacherSuccess<ApiUserProfile>(_toUserProfile(updated));
  }

  @override
  Future<PreacherResult<ApiUserProfile>> updateResidenceStatus(
    String devoteeId,
    DirectResidenceStatusRequestDto request,
  ) async {
    await _delay();
    final idx = _devotees.indexWhere((d) => d.id == devoteeId);
    if (idx == -1) {
      return PreacherError<ApiUserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Devotee not found in your authorised centre.',
          ),
        ),
      );
    }
    final updated = _devotees[idx].copyWith(
      residenceStatus: request.residenceStatus,
    );
    _devotees[idx] = updated;
    return PreacherSuccess<ApiUserProfile>(_toUserProfile(updated));
  }

  @override
  Future<PreacherResult<List<PreacherRegistrationItem>>>
      fetchPendingRegistrations({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return PreacherSuccess<List<PreacherRegistrationItem>>(
      List<PreacherRegistrationItem>.unmodifiable(_pendingRegistrations),
    );
  }

  @override
  Future<PreacherResult<void>> decideRegistration(
    String registrationId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    final validationErr = _validateDecision<void>(decision);
    if (validationErr != null) return validationErr;

    final idx = _pendingRegistrations.indexWhere((r) => r.id == registrationId);
    if (idx == -1) {
      return PreacherError<void>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This registration has already been decided.',
          ),
        ),
      );
    }
    _pendingRegistrations.removeAt(idx);
    return const PreacherSuccess<void>(null);
  }

  @override
  Future<PreacherResult<List<PreacherRequestItem>>> fetchPendingRequests({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return PreacherSuccess<List<PreacherRequestItem>>(
      List<PreacherRequestItem>.unmodifiable(_pendingRequests),
    );
  }

  @override
  Future<PreacherResult<PreacherRequestItem>> decideRequest(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    final validationErr = _validateDecision<PreacherRequestItem>(decision);
    if (validationErr != null) return validationErr;

    final idx = _pendingRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return PreacherError<PreacherRequestItem>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This request has already been decided.',
          ),
        ),
      );
    }
    final removed = _pendingRequests.removeAt(idx);
    return PreacherSuccess<PreacherRequestItem>(
      PreacherRequestItem(
        id: removed.id,
        requestType: removed.requestType,
        requesterId: removed.requesterId,
        requesterName: removed.requesterName,
        status: decision.decision == DecisionAction.approve
            ? 'APPROVED'
            : 'REJECTED',
        createdAt: removed.createdAt,
      ),
    );
  }

  @override
  Future<PreacherResult<List<PreacherRegistrationItem>>>
      fetchPendingOnboarding({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return PreacherSuccess<List<PreacherRegistrationItem>>(
      List<PreacherRegistrationItem>.unmodifiable(_pendingOnboarding),
    );
  }

  @override
  Future<PreacherResult<void>> decideOnboarding(
    String onboardingId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    final validationErr = _validateDecision<void>(decision);
    if (validationErr != null) return validationErr;

    final idx = _pendingOnboarding.indexWhere((r) => r.id == onboardingId);
    if (idx == -1) {
      return PreacherError<void>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This onboarding request has already been decided.',
          ),
        ),
      );
    }
    _pendingOnboarding.removeAt(idx);
    return const PreacherSuccess<void>(null);
  }

  @override
  Future<PreacherResult<List<SadhanaWeek>>> fetchDevoteeSadhanaHistory(
    String devoteeId, {
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    return PreacherSuccess<List<SadhanaWeek>>(<SadhanaWeek>[
      SadhanaWeek(
        weekStartDate: DateTime(2026, 12, 14),
        weekEndDate: DateTime(2026, 12, 20),
        locked: true,
        weeklyTotalScore: 84.50,
        finalWeeklyPercentage: 84.50,
        entries: const <SadhanaEntry>[],
      ),
      SadhanaWeek(
        weekStartDate: DateTime(2026, 12, 7),
        weekEndDate: DateTime(2026, 12, 13),
        locked: true,
        weeklyTotalScore: 79.25,
        finalWeeklyPercentage: 79.25,
        entries: const <SadhanaEntry>[],
      ),
    ]);
  }

  @override
  Future<PreacherResult<List<SevaAssignmentData>>> fetchDevoteeSevaHistory(
    String devoteeId, {
    DateTime? fromDate,
    DateTime? toDate,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    return PreacherSuccess<List<SevaAssignmentData>>(<SevaAssignmentData>[
      SevaAssignmentData(
        id: 'mock-sa-1',
        devoteeId: devoteeId,
        devoteeName: 'Arjuna Das',
        sevaId: 'seva-morning-offering',
        sevaName: 'Morning Offering',
        assignmentDate: DateTime(2026, 12, 21),
        status: SevaAssignmentDataStatus.verified,
      ),
      SevaAssignmentData(
        id: 'mock-sa-2',
        devoteeId: devoteeId,
        devoteeName: 'Arjuna Das',
        sevaId: 'seva-prasadam-area',
        sevaName: 'Prasadam Area Cleaning',
        assignmentDate: DateTime(2026, 12, 23),
        status: SevaAssignmentDataStatus.notReported,
      ),
    ]);
  }

  @override
  Future<PreacherResult<ApiUserProfile>> promoteCounselee(
    String devoteeId,
    GroupPromotionRequestDto request,
  ) async {
    await _delay();
    final idx = _devotees.indexWhere((d) => d.id == devoteeId);
    if (idx == -1) {
      return PreacherError<ApiUserProfile>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Not Found',
            status: 404,
            detail: 'Counselee not found.',
          ),
        ),
      );
    }
    final nextGroupName =
        _groupNamesById[request.targetGroupId] ?? request.targetGroupId;
    final old = _devotees[idx];
    final updated = MonitoredDevoteeItem(
      id: old.id,
      uniqueId: old.uniqueId,
      fullName: old.fullName,
      centreName: old.centreName,
      groupName: nextGroupName,
      residenceStatus: old.residenceStatus,
      accountStatus: old.accountStatus,
      relationship: old.relationship,
    );
    _devotees[idx] = updated;
    return PreacherSuccess<ApiUserProfile>(_toUserProfile(updated));
  }

  @override
  Future<PreacherResult<List<ResidenceStatusChangeItem>>>
      fetchPendingResidenceStatusRequests({
    int page = 0,
    int size = 50,
  }) async {
    await _delay();
    return PreacherSuccess<List<ResidenceStatusChangeItem>>(
      List<ResidenceStatusChangeItem>.unmodifiable(_pendingResidenceRequests),
    );
  }

  @override
  Future<PreacherResult<ResidenceStatusChangeItem>>
      decideResidenceStatusRequest(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    await _delay();
    final validationErr =
        _validateDecision<ResidenceStatusChangeItem>(decision);
    if (validationErr != null) return validationErr;

    final idx = _pendingResidenceRequests.indexWhere((r) => r.id == requestId);
    if (idx == -1) {
      return PreacherError<ResidenceStatusChangeItem>(
        AppFailure.fromProblemDetail(
          const ProblemDetail(
            type: 'about:blank',
            title: 'Conflict',
            status: 409,
            detail: 'This residence status request has already been decided.',
          ),
        ),
      );
    }
    final removed = _pendingResidenceRequests.removeAt(idx);
    return PreacherSuccess<ResidenceStatusChangeItem>(
      ResidenceStatusChangeItem(
        id: removed.id,
        userId: removed.userId,
        previousStatus: removed.previousStatus,
        requestedStatus: removed.requestedStatus,
        status: decision.decision == DecisionAction.approve
            ? 'APPROVED'
            : 'REJECTED',
        reason: removed.reason,
        decisionReason: decision.reason,
        reviewedAt: _clock().toUtc(),
        createdAt: removed.createdAt,
      ),
    );
  }
}

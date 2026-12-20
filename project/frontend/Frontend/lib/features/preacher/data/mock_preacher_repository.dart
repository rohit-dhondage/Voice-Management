import '../../../core/network/app_failure.dart';
import '../../../core/network/problem_detail.dart';
import '../../../core/session/session_models.dart';
import '../../../shared/models/decision_request.dart';
import '../domain/preacher_models.dart';
import 'preacher_repository.dart';

/// Deterministic mock for Preacher dashboard, deduplicated monitoring scope,
/// pending devotee registrations, workflow requests, and `[Proposed]` preacher onboarding.
class MockPreacherRepository implements PreacherRepository {
  MockPreacherRepository({
    this.simulatedDelay = const Duration(milliseconds: 300),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _seed();
  }

  final Duration simulatedDelay;
  final DateTime Function() _clock;

  final List<DevoteeSummary> _counselees = <DevoteeSummary>[];
  final List<DevoteeSummary> _centreResidents = <DevoteeSummary>[];
  final List<PreacherRegistrationItem> _pendingRegistrations =
      <PreacherRegistrationItem>[];
  final List<PreacherRequestItem> _pendingRequests = <PreacherRequestItem>[];
  final List<PreacherRegistrationItem> _pendingOnboarding =
      <PreacherRegistrationItem>[];

  void _seed() {
    final now = _clock().toUtc();

    // Note: u-shared-1 and u-shared-2 appear in BOTH lists intentionally to
    // verify SRS 3.2 deduplication in the monitoring view.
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
  }

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  PreacherError<T>? _validateDecision<T>(DecisionRequestDto decision) {
    if (decision.decision == DecisionAction.reject) {
      final reason = decision.reason?.trim() ?? '';
      if (reason.length < 3) {
        return PreacherError<T>(
          AppFailure.fromProblemDetail(
            const ProblemDetail(
              type: 'about:blank',
              title: 'Validation Failed',
              status: 400,
              detail: 'A rejection reason (at least 3 characters) is required.',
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
    }
    return null;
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
  Future<PreacherResult<List<DevoteeSummary>>> fetchCounselees() async {
    await _delay();
    return PreacherSuccess<List<DevoteeSummary>>(
      List<DevoteeSummary>.unmodifiable(_counselees),
    );
  }

  @override
  Future<PreacherResult<List<DevoteeSummary>>> fetchCentreResidents() async {
    await _delay();
    return PreacherSuccess<List<DevoteeSummary>>(
      List<DevoteeSummary>.unmodifiable(_centreResidents),
    );
  }

  @override
  Future<PreacherResult<List<PreacherRegistrationItem>>>
      fetchPendingRegistrations() async {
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
  Future<PreacherResult<List<PreacherRequestItem>>>
      fetchPendingRequests() async {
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
      fetchPendingOnboarding() async {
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
}

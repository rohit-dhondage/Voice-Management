import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/network/app_failure.dart';
import '../../../shared/models/decision_request.dart';
import '../../sadhana/domain/sadhana_models.dart';
import '../../seva/domain/seva_models.dart';
import '../../users/domain/user_models.dart';
import '../data/preacher_dtos.dart';
import '../data/preacher_repository.dart';
import '../domain/preacher_models.dart';

enum PreacherSection {
  monitoring('Monitoring'),
  registrations('Registrations'),
  requests('Requests');

  const PreacherSection(this.label);

  final String label;
}

enum MonitoringFilter {
  all('All', null),
  counselees('Counselees', DevoteeRelationship.counselee),
  residents('Centre Residents', DevoteeRelationship.resident),
  both('Both', DevoteeRelationship.both);

  const MonitoringFilter(this.label, this.apiRelationship);

  final String label;
  final DevoteeRelationship? apiRelationship;
}

class PreacherState {
  const PreacherState({
    this.section = PreacherSection.monitoring,
    this.monitoringFilter = MonitoringFilter.all,
    this.selectedGroupId,
    this.searchQuery = '',
    this.dashboard,
    this.devotees = const <MonitoredDevoteeItem>[],
    this.overlapCount = 0,
    this.pendingRegistrations = const <PreacherRegistrationItem>[],
    this.pendingOnboarding = const <PreacherRegistrationItem>[],
    this.pendingRequests = const <PreacherRequestItem>[],
    this.pendingResidenceRequests = const <ResidenceStatusChangeItem>[],
    this.isLoading = true,
    this.isLoadingDevotees = false,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final PreacherSection section;
  final MonitoringFilter monitoringFilter;
  final String? selectedGroupId;
  final String searchQuery;
  final PreacherDashboardData? dashboard;
  final List<MonitoredDevoteeItem> devotees;

  /// Count of devotees who are BOTH assigned counselees and active centre
  /// residents (derived from `relationship == BOTH`).
  final int overlapCount;

  final List<PreacherRegistrationItem> pendingRegistrations;
  final List<PreacherRegistrationItem> pendingOnboarding;
  final List<PreacherRequestItem> pendingRequests;
  final List<ResidenceStatusChangeItem> pendingResidenceRequests;
  final bool isLoading;
  final bool isLoadingDevotees;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  PreacherState copyWith({
    PreacherSection? section,
    MonitoringFilter? monitoringFilter,
    String? selectedGroupId,
    bool clearGroupId = false,
    String? searchQuery,
    PreacherDashboardData? dashboard,
    List<MonitoredDevoteeItem>? devotees,
    int? overlapCount,
    List<PreacherRegistrationItem>? pendingRegistrations,
    List<PreacherRegistrationItem>? pendingOnboarding,
    List<PreacherRequestItem>? pendingRequests,
    List<ResidenceStatusChangeItem>? pendingResidenceRequests,
    bool? isLoading,
    bool? isLoadingDevotees,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return PreacherState(
      section: section ?? this.section,
      monitoringFilter: monitoringFilter ?? this.monitoringFilter,
      selectedGroupId:
          clearGroupId ? null : (selectedGroupId ?? this.selectedGroupId),
      searchQuery: searchQuery ?? this.searchQuery,
      dashboard: dashboard ?? this.dashboard,
      devotees: devotees ?? this.devotees,
      overlapCount: overlapCount ?? this.overlapCount,
      pendingRegistrations: pendingRegistrations ?? this.pendingRegistrations,
      pendingOnboarding: pendingOnboarding ?? this.pendingOnboarding,
      pendingRequests: pendingRequests ?? this.pendingRequests,
      pendingResidenceRequests:
          pendingResidenceRequests ?? this.pendingResidenceRequests,
      isLoading: isLoading ?? this.isLoading,
      isLoadingDevotees: isLoadingDevotees ?? this.isLoadingDevotees,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class PreacherController extends Notifier<PreacherState> {
  @override
  PreacherState build() {
    Future<void>.microtask(loadAll);
    return const PreacherState();
  }

  PreacherRepository get _repo => ref.read(preacherRepositoryProvider);

  void selectSection(PreacherSection section) {
    if (state.section == section) return;
    state = state.copyWith(section: section);
  }

  Future<void> selectMonitoringFilter(MonitoringFilter filter) async {
    if (state.monitoringFilter == filter) return;
    state = state.copyWith(monitoringFilter: filter);
    await _reloadDevotees();
  }

  Future<void> selectGroupFilter(String? groupId) async {
    if (state.selectedGroupId == groupId) return;
    state = groupId == null
        ? state.copyWith(clearGroupId: true)
        : state.copyWith(selectedGroupId: groupId);
    await _reloadDevotees();
  }

  Future<void> setSearchQuery(String query) async {
    if (state.searchQuery == query) return;
    state = state.copyWith(searchQuery: query);
    await _reloadDevotees();
  }

  Future<void> loadAll() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOffline: false,
    );

    final futures = <Future<Object>>[
      _repo.fetchDashboard(),
      _repo.fetchMonitoredDevotees(
        groupId: state.selectedGroupId,
        relationship: state.monitoringFilter.apiRelationship,
        search: state.searchQuery,
      ),
      _repo.fetchPendingRegistrations(),
      _repo.fetchPendingRequests(),
      if (FeatureFlags.preacherOnboarding) _repo.fetchPendingOnboarding(),
      if (FeatureFlags.preacherResidenceStatusQueue)
        _repo.fetchPendingResidenceStatusRequests(),
    ];

    final results = await Future.wait<Object>(futures);
    var nextIdx = 0;
    final dashRes = results[nextIdx++] as PreacherResult<PreacherDashboardData>;
    final devoteesRes =
        results[nextIdx++] as PreacherResult<List<MonitoredDevoteeItem>>;
    final regsRes =
        results[nextIdx++] as PreacherResult<List<PreacherRegistrationItem>>;
    final reqsRes =
        results[nextIdx++] as PreacherResult<List<PreacherRequestItem>>;
    final onbRes = FeatureFlags.preacherOnboarding
        ? results[nextIdx++] as PreacherResult<List<PreacherRegistrationItem>>
        : const PreacherSuccess<List<PreacherRegistrationItem>>(
            <PreacherRegistrationItem>[],
          );
    final resReqRes = FeatureFlags.preacherResidenceStatusQueue
        ? results[nextIdx++] as PreacherResult<List<ResidenceStatusChangeItem>>
        : const PreacherSuccess<List<ResidenceStatusChangeItem>>(
            <ResidenceStatusChangeItem>[],
          );

    AppFailure? firstFailure;
    for (final res in <PreacherResult<dynamic>>[
      dashRes,
      devoteesRes,
      regsRes,
      reqsRes,
      onbRes,
      resReqRes,
    ]) {
      if (res is PreacherError<dynamic>) {
        firstFailure = res.failure;
        break;
      }
    }

    final loadedDevotees = switch (devoteesRes) {
      PreacherSuccess(:final value) => value,
      PreacherError() => state.devotees,
    };

    state = state.copyWith(
      dashboard: switch (dashRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.dashboard,
      },
      devotees: loadedDevotees,
      overlapCount: loadedDevotees
          .where((d) => d.relationship == DevoteeRelationship.both)
          .length,
      pendingRegistrations: switch (regsRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingRegistrations,
      },
      pendingOnboarding: switch (onbRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingOnboarding,
      },
      pendingRequests: switch (reqsRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingRequests,
      },
      pendingResidenceRequests: switch (resReqRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingResidenceRequests,
      },
      isLoading: false,
      errorMessage: firstFailure?.message,
      isOffline: firstFailure?.isOffline ?? false,
    );
  }

  Future<void> refresh() => loadAll();

  Future<void> _reloadDevotees() async {
    state = state.copyWith(isLoadingDevotees: true, clearError: true);
    final res = await _repo.fetchMonitoredDevotees(
      groupId: state.selectedGroupId,
      relationship: state.monitoringFilter.apiRelationship,
      search: state.searchQuery,
    );
    switch (res) {
      case PreacherSuccess(:final value):
        state = state.copyWith(
          devotees: value,
          overlapCount: value
              .where((d) => d.relationship == DevoteeRelationship.both)
              .length,
          isLoadingDevotees: false,
        );
      case PreacherError(:final failure):
        state = state.copyWith(
          isLoadingDevotees: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<PreacherResult<ApiUserProfile>> suspendDevotee(
    String devoteeId,
    SuspendDevoteeRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.suspendDevotee(devoteeId, request);
    if (result is PreacherSuccess<ApiUserProfile>) {
      await _reloadDevotees();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<PreacherResult<ApiUserProfile>> reactivateDevotee(
    String devoteeId,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.reactivateDevotee(devoteeId);
    if (result is PreacherSuccess<ApiUserProfile>) {
      await _reloadDevotees();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<PreacherResult<ApiUserProfile>> updateResidenceStatus(
    String devoteeId,
    DirectResidenceStatusRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.updateResidenceStatus(devoteeId, request);
    if (result is PreacherSuccess<ApiUserProfile>) {
      await _reloadDevotees();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<PreacherResult<void>> decideRegistration(
    String id,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.decideRegistration(id, decision);
    if (result is PreacherSuccess<void>) {
      await _refreshDashboardAndQueues();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<PreacherResult<void>> decideOnboarding(
    String id,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.decideOnboarding(id, decision);
    if (result is PreacherSuccess<void>) {
      await _refreshDashboardAndQueues();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<PreacherResult<PreacherRequestItem>> decideRequest(
    String id,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.decideRequest(id, decision);
    if (result is PreacherSuccess<PreacherRequestItem>) {
      await _refreshDashboardAndQueues();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<PreacherResult<List<SadhanaWeek>>> fetchDevoteeSadhanaHistory(
    String devoteeId,
  ) =>
      _repo.fetchDevoteeSadhanaHistory(devoteeId);

  Future<PreacherResult<List<SevaAssignmentData>>> fetchDevoteeSevaHistory(
    String devoteeId,
  ) =>
      _repo.fetchDevoteeSevaHistory(devoteeId);

  Future<PreacherResult<ApiUserProfile>> promoteCounselee(
    String devoteeId,
    GroupPromotionRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.promoteCounselee(devoteeId, request);
    if (result is PreacherSuccess<ApiUserProfile>) {
      await _reloadDevotees();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<PreacherResult<ResidenceStatusChangeItem>>
      decideResidenceStatusRequest(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.decideResidenceStatusRequest(requestId, decision);
    if (result is PreacherSuccess<ResidenceStatusChangeItem>) {
      await _refreshDashboardAndQueues();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<void> _refreshDashboardAndQueues() async {
    final futures = <Future<Object>>[
      _repo.fetchDashboard(),
      _repo.fetchPendingRegistrations(),
      _repo.fetchPendingRequests(),
      if (FeatureFlags.preacherOnboarding) _repo.fetchPendingOnboarding(),
      if (FeatureFlags.preacherResidenceStatusQueue)
        _repo.fetchPendingResidenceStatusRequests(),
    ];
    final results = await Future.wait<Object>(futures);
    var nextIdx = 0;
    final dashRes = results[nextIdx++] as PreacherResult<PreacherDashboardData>;
    final regsRes =
        results[nextIdx++] as PreacherResult<List<PreacherRegistrationItem>>;
    final reqsRes =
        results[nextIdx++] as PreacherResult<List<PreacherRequestItem>>;
    final onbRes = FeatureFlags.preacherOnboarding
        ? results[nextIdx++] as PreacherResult<List<PreacherRegistrationItem>>
        : const PreacherSuccess<List<PreacherRegistrationItem>>(
            <PreacherRegistrationItem>[],
          );
    final resReqRes = FeatureFlags.preacherResidenceStatusQueue
        ? results[nextIdx++] as PreacherResult<List<ResidenceStatusChangeItem>>
        : const PreacherSuccess<List<ResidenceStatusChangeItem>>(
            <ResidenceStatusChangeItem>[],
          );

    state = state.copyWith(
      dashboard: switch (dashRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.dashboard,
      },
      pendingRegistrations: switch (regsRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingRegistrations,
      },
      pendingOnboarding: switch (onbRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingOnboarding,
      },
      pendingRequests: switch (reqsRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingRequests,
      },
      pendingResidenceRequests: switch (resReqRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.pendingResidenceRequests,
      },
    );
  }
}

final preacherControllerProvider =
    NotifierProvider<PreacherController, PreacherState>(
  PreacherController.new,
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_failure.dart';
import '../../../shared/models/decision_request.dart';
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
  all('All'),
  counselees('Counselees'),
  residents('Centre Residents');

  const MonitoringFilter(this.label);

  final String label;
}

class PreacherState {
  const PreacherState({
    this.section = PreacherSection.monitoring,
    this.monitoringFilter = MonitoringFilter.all,
    this.dashboard,
    this.counselees = const <DevoteeSummary>[],
    this.centreResidents = const <DevoteeSummary>[],
    this.pendingRegistrations = const <PreacherRegistrationItem>[],
    this.pendingOnboarding = const <PreacherRegistrationItem>[],
    this.pendingRequests = const <PreacherRequestItem>[],
    this.isLoading = true,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final PreacherSection section;
  final MonitoringFilter monitoringFilter;
  final PreacherDashboardData? dashboard;
  final List<DevoteeSummary> counselees;
  final List<DevoteeSummary> centreResidents;
  final List<PreacherRegistrationItem> pendingRegistrations;
  final List<PreacherRegistrationItem> pendingOnboarding;
  final List<PreacherRequestItem> pendingRequests;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  /// Enforces **SRS 3.2 deduplication**: a devotee who is both an assigned
  /// counselee and an active resident of the preacher's centre appears ONLY ONCE.
  List<MonitoredDevotee> get deduplicatedDevotees {
    final map = <String, MonitoredDevotee>{};
    for (final c in counselees) {
      map[c.id] = MonitoredDevotee(
        devotee: c,
        isCounselee: true,
        isCentreResident: false,
      );
    }
    for (final r in centreResidents) {
      final existing = map[r.id];
      if (existing != null) {
        map[r.id] = MonitoredDevotee(
          devotee: existing.devotee,
          isCounselee: true,
          isCentreResident: true,
        );
      } else {
        map[r.id] = MonitoredDevotee(
          devotee: r,
          isCounselee: false,
          isCentreResident: true,
        );
      }
    }

    final list = map.values.toList()
      ..sort((a, b) => a.devotee.fullName.compareTo(b.devotee.fullName));

    return switch (monitoringFilter) {
      MonitoringFilter.all => list,
      MonitoringFilter.counselees =>
        list.where((m) => m.isCounselee).toList(growable: false),
      MonitoringFilter.residents =>
        list.where((m) => m.isCentreResident).toList(growable: false),
    };
  }

  ProfileCountPair get uniqueMonitoringCount {
    final ids = <String>{
      ...counselees.map((e) => e.id),
      ...centreResidents.map((e) => e.id),
    };
    return ProfileCountPair(
      uniqueTotal: ids.length,
      overlapCount: counselees.length + centreResidents.length - ids.length,
    );
  }

  PreacherState copyWith({
    PreacherSection? section,
    MonitoringFilter? monitoringFilter,
    PreacherDashboardData? dashboard,
    List<DevoteeSummary>? counselees,
    List<DevoteeSummary>? centreResidents,
    List<PreacherRegistrationItem>? pendingRegistrations,
    List<PreacherRegistrationItem>? pendingOnboarding,
    List<PreacherRequestItem>? pendingRequests,
    bool? isLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return PreacherState(
      section: section ?? this.section,
      monitoringFilter: monitoringFilter ?? this.monitoringFilter,
      dashboard: dashboard ?? this.dashboard,
      counselees: counselees ?? this.counselees,
      centreResidents: centreResidents ?? this.centreResidents,
      pendingRegistrations: pendingRegistrations ?? this.pendingRegistrations,
      pendingOnboarding: pendingOnboarding ?? this.pendingOnboarding,
      pendingRequests: pendingRequests ?? this.pendingRequests,
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class ProfileCountPair {
  const ProfileCountPair({
    required this.uniqueTotal,
    required this.overlapCount,
  });

  final int uniqueTotal;
  final int overlapCount;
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

  void selectMonitoringFilter(MonitoringFilter filter) {
    if (state.monitoringFilter == filter) return;
    state = state.copyWith(monitoringFilter: filter);
  }

  Future<void> loadAll() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOffline: false,
    );

    final results = await Future.wait<Object>([
      _repo.fetchDashboard(),
      _repo.fetchCounselees(),
      _repo.fetchCentreResidents(),
      _repo.fetchPendingRegistrations(),
      _repo.fetchPendingOnboarding(),
      _repo.fetchPendingRequests(),
    ]);

    final dashRes = results[0] as PreacherResult<PreacherDashboardData>;
    final counseleesRes = results[1] as PreacherResult<List<DevoteeSummary>>;
    final residentsRes = results[2] as PreacherResult<List<DevoteeSummary>>;
    final regsRes =
        results[3] as PreacherResult<List<PreacherRegistrationItem>>;
    final onbRes =
        results[4] as PreacherResult<List<PreacherRegistrationItem>>;
    final reqsRes = results[5] as PreacherResult<List<PreacherRequestItem>>;

    AppFailure? firstFailure;
    for (final res in <PreacherResult<dynamic>>[
      dashRes,
      counseleesRes,
      residentsRes,
      regsRes,
      onbRes,
      reqsRes,
    ]) {
      if (res is PreacherError<dynamic>) {
        firstFailure = res.failure;
        break;
      }
    }

    state = state.copyWith(
      dashboard: switch (dashRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.dashboard,
      },
      counselees: switch (counseleesRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.counselees,
      },
      centreResidents: switch (residentsRes) {
        PreacherSuccess(:final value) => value,
        PreacherError() => state.centreResidents,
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
      isLoading: false,
      errorMessage: firstFailure?.message,
      isOffline: firstFailure?.isOffline ?? false,
    );
  }

  Future<void> refresh() => loadAll();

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

  Future<void> _refreshDashboardAndQueues() async {
    final results = await Future.wait<Object>([
      _repo.fetchDashboard(),
      _repo.fetchPendingRegistrations(),
      _repo.fetchPendingOnboarding(),
      _repo.fetchPendingRequests(),
    ]);
    final dashRes = results[0] as PreacherResult<PreacherDashboardData>;
    final regsRes =
        results[1] as PreacherResult<List<PreacherRegistrationItem>>;
    final onbRes =
        results[2] as PreacherResult<List<PreacherRegistrationItem>>;
    final reqsRes = results[3] as PreacherResult<List<PreacherRequestItem>>;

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
    );
  }
}

final preacherControllerProvider =
    NotifierProvider<PreacherController, PreacherState>(
  PreacherController.new,
);

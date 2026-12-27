import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/server_clock.dart';
import '../../../shared/models/decision_request.dart';
import '../../seva/domain/seva_models.dart';
import '../data/im_dtos.dart';
import '../data/im_repository.dart';
import '../data/mock_im_repository.dart';
import '../domain/im_models.dart';

enum ImSection {
  completions('Completions'),
  shortages('Shortages'),
  catalogue('Catalogue'),
  assign('Assign'),
  appointment('Appointment');

  const ImSection(this.label);

  final String label;
}

class ImState {
  const ImState({
    this.section = ImSection.completions,
    this.dashboard,
    this.catalogue = const <SevaCatalogueItem>[],
    this.assignments = const <SevaAssignmentData>[],
    this.completions = const <SevaCompletion>[],
    this.shortages = const <SevaShortageItem>[],
    this.dayTable = const <SevaAvailabilityItem>[],
    this.devotees = const <ImDevoteeLookupItem>[],
    this.currentAppointment,
    this.appointmentHistory = const <ImAppointmentData>[],
    this.isLoading = true,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final ImSection section;
  final ImDashboardData? dashboard;
  final List<SevaCatalogueItem> catalogue;
  final List<SevaAssignmentData> assignments;
  final List<SevaCompletion> completions;
  final List<SevaShortageItem> shortages;
  final List<SevaAvailabilityItem> dayTable;
  final List<ImDevoteeLookupItem> devotees;
  final ImAppointmentData? currentAppointment;
  final List<ImAppointmentData> appointmentHistory;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  ImState copyWith({
    ImSection? section,
    ImDashboardData? dashboard,
    List<SevaCatalogueItem>? catalogue,
    List<SevaAssignmentData>? assignments,
    List<SevaCompletion>? completions,
    List<SevaShortageItem>? shortages,
    List<SevaAvailabilityItem>? dayTable,
    List<ImDevoteeLookupItem>? devotees,
    ImAppointmentData? currentAppointment,
    bool clearCurrentAppointment = false,
    List<ImAppointmentData>? appointmentHistory,
    bool? isLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return ImState(
      section: section ?? this.section,
      dashboard: dashboard ?? this.dashboard,
      catalogue: catalogue ?? this.catalogue,
      assignments: assignments ?? this.assignments,
      completions: completions ?? this.completions,
      shortages: shortages ?? this.shortages,
      dayTable: dayTable ?? this.dayTable,
      devotees: devotees ?? this.devotees,
      currentAppointment: clearCurrentAppointment
          ? null
          : (currentAppointment ?? this.currentAppointment),
      appointmentHistory: appointmentHistory ?? this.appointmentHistory,
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class ImController extends Notifier<ImState> {
  @override
  ImState build() {
    Future<void>.microtask(loadAll);
    return const ImState();
  }

  ImRepository get _repo => ref.read(imRepositoryProvider);

  void selectSection(ImSection section) {
    if (state.section == section) return;
    state = state.copyWith(section: section);
  }

  Future<void> loadAll() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOffline: false,
    );

    final nowUtc = ref.read(serverClockProvider).nowUtc();
    final ist = AppDateTimeUtils.toIstWallClock(nowUtc);
    final today = DateTime(ist.year, ist.month, ist.day);

    final results = await Future.wait<Object>([
      _repo.fetchDashboard(),
      _repo.fetchCatalogue(),
      _repo.fetchPendingCompletions(),
      _repo.fetchShortages(),
      if (FeatureFlags.imDayTable) _repo.fetchDayTable(today),
      if (FeatureFlags.imDevoteeLookup) _repo.fetchDevotees(),
      if (FeatureFlags.imAppointments) _repo.fetchCurrentAppointment(),
      if (FeatureFlags.imAppointments) _repo.fetchAppointmentHistory(),
    ]);

    var idx = 0;
    final dashRes = results[idx++] as ImResult<ImDashboardData>;
    final catRes = results[idx++] as ImResult<List<SevaCatalogueItem>>;
    final compRes = results[idx++] as ImResult<List<SevaCompletion>>;
    final shortRes = results[idx++] as ImResult<List<SevaShortageItem>>;
    final dayRes = FeatureFlags.imDayTable
        ? results[idx++] as ImResult<List<SevaAvailabilityItem>>
        : null;
    final devRes = FeatureFlags.imDevoteeLookup
        ? results[idx++] as ImResult<List<ImDevoteeLookupItem>>
        : null;
    final curApptRes = FeatureFlags.imAppointments
        ? results[idx++] as ImResult<ImAppointmentData?>
        : null;
    final histApptRes = FeatureFlags.imAppointments
        ? results[idx++] as ImResult<List<ImAppointmentData>>
        : null;

    AppFailure? firstFailure;
    for (final res in <ImResult<dynamic>?>[
      dashRes,
      catRes,
      compRes,
      shortRes,
    ]) {
      if (res is ImError<dynamic>) {
        firstFailure = res.failure;
        break;
      }
    }

    final repo = _repo;
    final seededAssignments = repo is MockImRepository
        ? repo.seededAssignments
        : state.assignments;

    state = state.copyWith(
      dashboard: switch (dashRes) {
        ImSuccess(:final value) => value,
        ImError() => state.dashboard,
      },
      catalogue: switch (catRes) {
        ImSuccess(:final value) => value,
        ImError() => state.catalogue,
      },
      assignments: seededAssignments,
      completions: switch (compRes) {
        ImSuccess(:final value) => value,
        ImError() => state.completions,
      },
      shortages: switch (shortRes) {
        ImSuccess(:final value) => value,
        ImError() => state.shortages,
      },
      dayTable: dayRes is ImSuccess<List<SevaAvailabilityItem>>
          ? dayRes.value
          : state.dayTable,
      devotees: devRes is ImSuccess<List<ImDevoteeLookupItem>>
          ? devRes.value
          : state.devotees,
      currentAppointment: curApptRes is ImSuccess<ImAppointmentData?>
          ? curApptRes.value
          : state.currentAppointment,
      appointmentHistory: histApptRes is ImSuccess<List<ImAppointmentData>>
          ? histApptRes.value
          : state.appointmentHistory,
      isLoading: false,
      errorMessage: firstFailure?.message,
      isOffline: firstFailure?.isOffline ?? false,
    );
  }

  Future<void> refresh() => loadAll();

  Future<ImResult<SevaCatalogueItem>> updateCapacity(
    String sevaId,
    int capacityPerDay,
  ) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.updateSevaCapacity(
      sevaId,
      ImSevaCapacityUpdateRequestDto(capacityPerDay: capacityPerDay),
    );
    if (res is ImSuccess<SevaCatalogueItem>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<SevaAssignmentData>> createAssignment(
    SevaAssignmentCreateRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.createAssignment(request);
    if (res is ImSuccess<SevaAssignmentData>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<SevaAssignmentData>> releaseAssignment(
    String assignmentId,
  ) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.updateAssignment(
      assignmentId,
      const SevaAssignmentUpdateRequestDto(status: 'RELEASED'),
    );
    if (res is ImSuccess<SevaAssignmentData>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<SevaCompletion>> decideCompletion(
    String completionId,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.decideCompletion(completionId, decision);
    if (res is ImSuccess<SevaCompletion>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<ImAppointmentData>> resignAppointment() async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.resignAppointment();
    if (res is ImSuccess<ImAppointmentData>) {
      state = state.copyWith(
        clearCurrentAppointment: true,
        appointmentHistory: <ImAppointmentData>[
          res.value,
          ...state.appointmentHistory.where((a) => a.id != res.value.id),
        ],
      );
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<void>> endDevoteeBreak(String devoteeId) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.endDevoteeBreak(devoteeId);
    if (res is ImSuccess<void>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<SevaCatalogueItem>> createCustomSeva(
    CustomSevaCreateRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.createCustomSeva(request);
    if (res is ImSuccess<SevaCatalogueItem>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<SevaCatalogueItem>> updateCustomSeva(
    String sevaId,
    CustomSevaUpdateRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.updateCustomSeva(sevaId, request);
    if (res is ImSuccess<SevaCatalogueItem>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<ImAppointmentData>> appointIm(
    ImAppointmentCreateRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.appointIm(request);
    if (res is ImSuccess<ImAppointmentData>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }

  Future<ImResult<ImAppointmentData>> terminateAppointment(
    String appointmentId, {
    String? reason,
  }) async {
    state = state.copyWith(isMutating: true);
    final res = await _repo.terminateAppointment(
      appointmentId,
      request: reason == null || reason.trim().isEmpty
          ? null
          : ImAppointmentTerminateRequestDto(reason: reason.trim()),
    );
    if (res is ImSuccess<ImAppointmentData>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return res;
  }
}

final imControllerProvider =
    NotifierProvider<ImController, ImState>(ImController.new);

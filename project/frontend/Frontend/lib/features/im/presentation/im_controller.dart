import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_failure.dart';
import '../../../shared/models/decision_request.dart';
import '../../seva/domain/seva_models.dart';
import '../data/im_dtos.dart';
import '../data/im_repository.dart';
import '../domain/im_models.dart';

enum ImSection {
  requests('Requests'),
  completions('Completions'),
  changes('Changes'),
  slots('Slots'),
  shortages('Shortages'),
  appointment('Appointment');

  const ImSection(this.label);

  final String label;
}

class ImState {
  const ImState({
    this.section = ImSection.requests,
    this.dashboard,
    this.requests = const <SevaRequest>[],
    this.completions = const <SevaCompletion>[],
    this.changeRequests = const <SevaChangeRequest>[],
    this.slots = const <SevaSlot>[],
    this.shortages = const <SevaShortageItem>[],
    this.currentAppointment,
    this.appointmentHistory = const <ImAppointmentData>[],
    this.isLoading = true,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final ImSection section;
  final ImDashboardData? dashboard;
  final List<SevaRequest> requests;
  final List<SevaCompletion> completions;
  final List<SevaChangeRequest> changeRequests;
  final List<SevaSlot> slots;
  final List<SevaShortageItem> shortages;
  final ImAppointmentData? currentAppointment;
  final List<ImAppointmentData> appointmentHistory;
  final bool isLoading;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  ImState copyWith({
    ImSection? section,
    ImDashboardData? dashboard,
    List<SevaRequest>? requests,
    List<SevaCompletion>? completions,
    List<SevaChangeRequest>? changeRequests,
    List<SevaSlot>? slots,
    List<SevaShortageItem>? shortages,
    ImAppointmentData? currentAppointment,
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
      requests: requests ?? this.requests,
      completions: completions ?? this.completions,
      changeRequests: changeRequests ?? this.changeRequests,
      slots: slots ?? this.slots,
      shortages: shortages ?? this.shortages,
      currentAppointment: currentAppointment ?? this.currentAppointment,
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

    final results = await Future.wait<Object>([
      _repo.fetchDashboard(),
      _repo.fetchRequests(),
      _repo.fetchPendingCompletions(),
      _repo.fetchChangeRequests(),
      _repo.fetchSlots(),
      _repo.fetchShortages(),
      _repo.fetchCurrentAppointment(),
      _repo.fetchAppointmentHistory(),
    ]);

    final dashRes = results[0] as ImResult<ImDashboardData>;
    final reqsRes = results[1] as ImResult<List<SevaRequest>>;
    final compRes = results[2] as ImResult<List<SevaCompletion>>;
    final chgRes = results[3] as ImResult<List<SevaChangeRequest>>;
    final slotsRes = results[4] as ImResult<List<SevaSlot>>;
    final shortRes = results[5] as ImResult<List<SevaShortageItem>>;
    final curApptRes = results[6] as ImResult<ImAppointmentData>;
    final histApptRes = results[7] as ImResult<List<ImAppointmentData>>;

    AppFailure? firstFailure;
    for (final res in <ImResult<dynamic>>[
      dashRes,
      reqsRes,
      compRes,
      chgRes,
      slotsRes,
      shortRes,
    ]) {
      if (res is ImError<dynamic>) {
        firstFailure = res.failure;
        break;
      }
    }

    state = state.copyWith(
      dashboard: switch (dashRes) {
        ImSuccess(:final value) => value,
        ImError() => state.dashboard,
      },
      requests: switch (reqsRes) {
        ImSuccess(:final value) => value,
        ImError() => state.requests,
      },
      completions: switch (compRes) {
        ImSuccess(:final value) => value,
        ImError() => state.completions,
      },
      changeRequests: switch (chgRes) {
        ImSuccess(:final value) => value,
        ImError() => state.changeRequests,
      },
      slots: switch (slotsRes) {
        ImSuccess(:final value) => value,
        ImError() => state.slots,
      },
      shortages: switch (shortRes) {
        ImSuccess(:final value) => value,
        ImError() => state.shortages,
      },
      currentAppointment: switch (curApptRes) {
        ImSuccess(:final value) => value,
        ImError() => state.currentAppointment,
      },
      appointmentHistory: switch (histApptRes) {
        ImSuccess(:final value) => value,
        ImError() => state.appointmentHistory,
      },
      isLoading: false,
      errorMessage: firstFailure?.message,
      isOffline: firstFailure?.isOffline ?? false,
    );
  }

  Future<void> refresh() => loadAll();

  Future<ImResult<SevaAssignment>> allocateAssignment(
    SevaAssignmentCreateRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.createAssignment(request);
    if (result is ImSuccess<SevaAssignment>) {
      await _refreshOperationalData();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<ImResult<SevaSlot>> updateSlot(
    String slotId,
    SevaSlotUpdateRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.updateSlot(slotId, request);
    if (result is ImSuccess<SevaSlot>) {
      await _refreshOperationalData();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<ImResult<SevaCompletion>> decideCompletion(
    String completionId,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.decideCompletion(completionId, decision);
    if (result is ImSuccess<SevaCompletion>) {
      await _refreshOperationalData();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<ImResult<SevaChangeRequest>> decideChangeRequest(
    String changeRequestId,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.decideChangeRequest(changeRequestId, decision);
    if (result is ImSuccess<SevaChangeRequest>) {
      await _refreshOperationalData();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<void> _refreshOperationalData() async {
    final results = await Future.wait<Object>([
      _repo.fetchDashboard(),
      _repo.fetchRequests(),
      _repo.fetchPendingCompletions(),
      _repo.fetchChangeRequests(),
      _repo.fetchSlots(),
      _repo.fetchShortages(),
    ]);
    state = state.copyWith(
      dashboard: switch (results[0] as ImResult<ImDashboardData>) {
        ImSuccess(:final value) => value,
        ImError() => state.dashboard,
      },
      requests: switch (results[1] as ImResult<List<SevaRequest>>) {
        ImSuccess(:final value) => value,
        ImError() => state.requests,
      },
      completions: switch (results[2] as ImResult<List<SevaCompletion>>) {
        ImSuccess(:final value) => value,
        ImError() => state.completions,
      },
      changeRequests: switch (results[3] as ImResult<List<SevaChangeRequest>>) {
        ImSuccess(:final value) => value,
        ImError() => state.changeRequests,
      },
      slots: switch (results[4] as ImResult<List<SevaSlot>>) {
        ImSuccess(:final value) => value,
        ImError() => state.slots,
      },
      shortages: switch (results[5] as ImResult<List<SevaShortageItem>>) {
        ImSuccess(:final value) => value,
        ImError() => state.shortages,
      },
    );
  }
}

final imControllerProvider =
    NotifierProvider<ImController, ImState>(
  ImController.new,
);

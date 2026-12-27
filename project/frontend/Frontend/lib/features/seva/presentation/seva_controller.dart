import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/network/app_failure.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/server_clock.dart';
import '../../../shared/models/decision_request.dart';
import '../data/seva_dtos.dart';
import '../data/seva_repository.dart';
import '../domain/seva_models.dart';

enum SevaSection {
  mySevas('My Sevas'),
  catalogue('Catalogue'),
  roster('Roster');

  const SevaSection(this.label);

  final String label;
}

class SevaState {
  const SevaState({
    required this.weekStartDate,
    this.section = SevaSection.mySevas,
    this.selectedRosterDay,
    this.assignments = const <SevaAssignmentData>[],
    this.completions = const <SevaCompletion>[],
    this.catalogue = const <SevaCatalogueItem>[],
    this.roster,
    this.weekStatus,
    this.weeklyProgress,
    this.availabilityByDateKey = const <String, List<SevaAvailabilityItem>>{},
    this.incomingReplacements = const <SevaReplacementRequestData>[],
    this.outgoingReplacements = const <SevaReplacementRequestData>[],
    this.isLoading = true,
    this.isRosterLoading = false,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final DateTime weekStartDate;
  final SevaSection section;
  final DateTime? selectedRosterDay;
  final List<SevaAssignmentData> assignments;
  final List<SevaCompletion> completions;
  final List<SevaCatalogueItem> catalogue;
  final WeeklySevaRosterData? roster;
  final SevaWeekStatusData? weekStatus;
  final SevaWeeklyProgressData? weeklyProgress;
  final Map<String, List<SevaAvailabilityItem>> availabilityByDateKey;
  final List<SevaReplacementRequestData> incomingReplacements;
  final List<SevaReplacementRequestData> outgoingReplacements;
  final bool isLoading;
  final bool isRosterLoading;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  SevaAssignmentData? assignmentById(String id) {
    for (final item in assignments) {
      if (item.id == id) return item;
    }
    final cells = roster?.cells;
    if (cells != null) {
      for (final cell in cells) {
        for (final item in cell.assignments) {
          if (item.id == id) return item;
        }
      }
    }
    return null;
  }

  SevaCatalogueItem? catalogueItemById(String sevaId) {
    for (final item in catalogue) {
      if (item.id == sevaId) return item;
    }
    return null;
  }

  List<SevaAvailabilityItem>? availabilityForDate(DateTime date) =>
      availabilityByDateKey[AppDateTimeUtils.formatDateForApi(date)];

  SevaState copyWith({
    DateTime? weekStartDate,
    SevaSection? section,
    DateTime? selectedRosterDay,
    bool clearSelectedRosterDay = false,
    List<SevaAssignmentData>? assignments,
    List<SevaCompletion>? completions,
    List<SevaCatalogueItem>? catalogue,
    WeeklySevaRosterData? roster,
    SevaWeekStatusData? weekStatus,
    bool clearWeekStatus = false,
    SevaWeeklyProgressData? weeklyProgress,
    bool clearWeeklyProgress = false,
    Map<String, List<SevaAvailabilityItem>>? availabilityByDateKey,
    List<SevaReplacementRequestData>? incomingReplacements,
    List<SevaReplacementRequestData>? outgoingReplacements,
    bool? isLoading,
    bool? isRosterLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return SevaState(
      weekStartDate: weekStartDate ?? this.weekStartDate,
      section: section ?? this.section,
      selectedRosterDay: clearSelectedRosterDay
          ? null
          : (selectedRosterDay ?? this.selectedRosterDay),
      assignments: assignments ?? this.assignments,
      completions: completions ?? this.completions,
      catalogue: catalogue ?? this.catalogue,
      roster: roster ?? this.roster,
      weekStatus: clearWeekStatus ? null : (weekStatus ?? this.weekStatus),
      weeklyProgress: clearWeeklyProgress
          ? null
          : (weeklyProgress ?? this.weeklyProgress),
      availabilityByDateKey:
          availabilityByDateKey ?? this.availabilityByDateKey,
      incomingReplacements: incomingReplacements ?? this.incomingReplacements,
      outgoingReplacements: outgoingReplacements ?? this.outgoingReplacements,
      isLoading: isLoading ?? this.isLoading,
      isRosterLoading: isRosterLoading ?? this.isRosterLoading,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class SevaController extends Notifier<SevaState> {
  @override
  SevaState build() {
    final nowUtc = ref.watch(serverClockProvider).nowUtc();
    final ist = AppDateTimeUtils.toIstWallClock(nowUtc);
    final today = DateTime(ist.year, ist.month, ist.day);
    final weekStart = AppDateTimeUtils.weekStartMonday(today);
    Future<void>.microtask(loadAll);
    return SevaState(weekStartDate: weekStart);
  }

  SevaRepository get _repo => ref.read(sevaRepositoryProvider);

  void selectSection(SevaSection section) {
    if (state.section == section) return;
    state = state.copyWith(section: section);
  }

  void selectRosterDay(DateTime? day) {
    if (day == null) {
      state = state.copyWith(clearSelectedRosterDay: true);
      return;
    }
    state = state.copyWith(
      selectedRosterDay: DateTime(day.year, day.month, day.day),
    );
  }

  Future<void> loadAll() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOffline: false,
    );

    final weekStart = state.weekStartDate;

    final results = await Future.wait<Object>([
      _repo.fetchMyAssignments(),
      _repo.fetchMyCompletions(),
      _repo.fetchCatalogue(),
      _repo.fetchWeeklyRoster(weekStart),
      if (FeatureFlags.sevaWeekStatus) _repo.fetchWeekStatus(weekStart),
      if (FeatureFlags.sevaWeeklyProgress) _repo.fetchWeeklyProgress(weekStart),
      if (FeatureFlags.sevaPeerReplacement) _repo.fetchIncomingReplacements(),
      if (FeatureFlags.sevaPeerReplacement) _repo.fetchOutgoingReplacements(),
    ]);

    var idx = 0;
    final assignmentsResult =
        results[idx++] as SevaResult<List<SevaAssignmentData>>;
    final completionsResult =
        results[idx++] as SevaResult<List<SevaCompletion>>;
    final catalogueResult =
        results[idx++] as SevaResult<List<SevaCatalogueItem>>;
    final rosterResult = results[idx++] as SevaResult<WeeklySevaRosterData>;
    final weekStatusResult = FeatureFlags.sevaWeekStatus
        ? results[idx++] as SevaResult<SevaWeekStatusData?>
        : null;
    final progressResult = FeatureFlags.sevaWeeklyProgress
        ? results[idx++] as SevaResult<SevaWeeklyProgressData?>
        : null;
    final incomingResult = FeatureFlags.sevaPeerReplacement
        ? results[idx++] as SevaResult<List<SevaReplacementRequestData>>
        : null;
    final outgoingResult = FeatureFlags.sevaPeerReplacement
        ? results[idx++] as SevaResult<List<SevaReplacementRequestData>>
        : null;

    AppFailure? firstFailure;
    for (final res in <SevaResult<dynamic>?>[
      assignmentsResult,
      completionsResult,
      catalogueResult,
      rosterResult,
      weekStatusResult,
      progressResult,
      incomingResult,
      outgoingResult,
    ]) {
      if (res is SevaError<dynamic>) {
        firstFailure = res.failure;
        break;
      }
    }

    state = state.copyWith(
      assignments: switch (assignmentsResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.assignments,
      },
      completions: switch (completionsResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.completions,
      },
      catalogue: switch (catalogueResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.catalogue,
      },
      roster: switch (rosterResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.roster,
      },
      weekStatus: weekStatusResult is SevaSuccess<SevaWeekStatusData?>
          ? weekStatusResult.value
          : state.weekStatus,
      weeklyProgress: progressResult is SevaSuccess<SevaWeeklyProgressData?>
          ? progressResult.value
          : state.weeklyProgress,
      incomingReplacements:
          incomingResult is SevaSuccess<List<SevaReplacementRequestData>>
              ? incomingResult.value
              : state.incomingReplacements,
      outgoingReplacements:
          outgoingResult is SevaSuccess<List<SevaReplacementRequestData>>
              ? outgoingResult.value
              : state.outgoingReplacements,
      isLoading: false,
      errorMessage: firstFailure?.message,
      isOffline: firstFailure?.isOffline ?? false,
    );
  }

  Future<void> refresh() => loadAll();

  Future<void> loadRosterWeek(DateTime weekStartDate) async {
    final normalized = AppDateTimeUtils.weekStartMonday(weekStartDate);
    state = state.copyWith(
      weekStartDate: normalized,
      clearSelectedRosterDay: true,
      isRosterLoading: true,
      clearError: true,
      isOffline: false,
    );

    final rosterResult = await _repo.fetchWeeklyRoster(normalized);
    SevaWeekStatusData? nextStatus = state.weekStatus;
    if (FeatureFlags.sevaWeekStatus) {
      final statusRes = await _repo.fetchWeekStatus(normalized);
      if (statusRes is SevaSuccess<SevaWeekStatusData?>) {
        nextStatus = statusRes.value;
      }
    }

    switch (rosterResult) {
      case SevaSuccess(:final value):
        state = state.copyWith(
          roster: value,
          weekStatus: nextStatus,
          isRosterLoading: false,
        );
      case SevaError(:final failure):
        state = state.copyWith(
          isRosterLoading: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<void> loadAvailabilityForDate(DateTime date) async {
    if (!FeatureFlags.sevaAvailability) return;
    final key = AppDateTimeUtils.formatDateForApi(date);
    final result = await _repo.fetchAvailability(date);
    if (result case SevaSuccess(:final value)) {
      state = state.copyWith(
        availabilityByDateKey: <String, List<SevaAvailabilityItem>>{
          ...state.availabilityByDateKey,
          key: value,
        },
      );
    }
  }

  Future<SevaResult<SevaAssignmentData>> bookSeva(
    SevaBookingCreateRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.bookSeva(request);
    if (result is SevaSuccess<SevaAssignmentData>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<SevaResult<SevaCompletion>> reportCompletion(
    String assignmentId,
    SevaCompletionReportRequestDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.reportCompletion(assignmentId, request);
    if (result is SevaSuccess<SevaCompletion>) {
      final assignmentsRes = await _repo.fetchMyAssignments();
      final completionsRes = await _repo.fetchMyCompletions();
      final rosterRes = await _repo.fetchWeeklyRoster(state.weekStartDate);
      state = state.copyWith(
        assignments: switch (assignmentsRes) {
          SevaSuccess(:final value) => value,
          SevaError() => state.assignments,
        },
        completions: switch (completionsRes) {
          SevaSuccess(:final value) => value,
          SevaError() => state.completions,
        },
        roster: switch (rosterRes) {
          SevaSuccess(:final value) => value,
          SevaError() => state.roster,
        },
      );
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<SevaResult<List<SevaReplacementRequestData>>> sendReplacementRequests(
    String assignmentId,
    SevaReplacementRequestCreateDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.sendReplacementRequests(assignmentId, request);
    if (result is SevaSuccess<List<SevaReplacementRequestData>>) {
      final outRes = await _repo.fetchOutgoingReplacements();
      if (outRes case SevaSuccess(:final value)) {
        state = state.copyWith(outgoingReplacements: value);
      }
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<SevaResult<SevaReplacementRequestData>> decideReplacement(
    String requestId,
    DecisionRequestDto decision,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.decideReplacement(requestId, decision);
    if (result is SevaSuccess<SevaReplacementRequestData>) {
      await loadAll();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<SevaResult<SevaReplacementRequestData>> cancelReplacement(
    String requestId,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.cancelReplacement(requestId);
    if (result is SevaSuccess<SevaReplacementRequestData>) {
      final outRes = await _repo.fetchOutgoingReplacements();
      if (outRes case SevaSuccess(:final value)) {
        state = state.copyWith(outgoingReplacements: value);
      }
    }
    state = state.copyWith(isMutating: false);
    return result;
  }
}

final sevaControllerProvider =
    NotifierProvider<SevaController, SevaState>(SevaController.new);

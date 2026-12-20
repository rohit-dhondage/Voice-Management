import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/app_failure.dart';
import '../../../core/utils/date_time_utils.dart';
import '../data/seva_dtos.dart';
import '../data/seva_repository.dart';
import '../domain/seva_models.dart';

enum SevaSection {
  mySevas('My Sevas'),
  requests('Requests'),
  roster('Roster');

  const SevaSection(this.label);

  final String label;
}

class SevaState {
  const SevaState({
    required this.weekStartDate,
    this.section = SevaSection.mySevas,
    this.selectedRosterDay,
    this.assignments = const <SevaAssignment>[],
    this.requests = const <SevaRequest>[],
    this.completions = const <SevaCompletion>[],
    this.catalogue = const <SevaCatalogueItem>[],
    this.slots = const <SevaSlot>[],
    this.roster,
    this.isLoading = true,
    this.isRosterLoading = false,
    this.isMutating = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final DateTime weekStartDate;
  final SevaSection section;
  final DateTime? selectedRosterDay;
  final List<SevaAssignment> assignments;
  final List<SevaRequest> requests;
  final List<SevaCompletion> completions;
  final List<SevaCatalogueItem> catalogue;
  final List<SevaSlot> slots;
  final WeeklySevaRoster? roster;
  final bool isLoading;
  final bool isRosterLoading;
  final bool isMutating;
  final String? errorMessage;
  final bool isOffline;

  List<SevaAssignment> get filteredRosterAssignments {
    final all = roster?.assignments ?? const <SevaAssignment>[];
    final day = selectedRosterDay;
    if (day == null) return all;
    return all
        .where(
          (a) =>
              a.assignmentDate.year == day.year &&
              a.assignmentDate.month == day.month &&
              a.assignmentDate.day == day.day,
        )
        .toList(growable: false);
  }

  /// Looks up assignment metadata for displaying completion history without
  /// leaking raw IDs.
  SevaAssignment? assignmentById(String id) {
    for (final item in assignments) {
      if (item.id == id) return item;
    }
    final rosterItems = roster?.assignments;
    if (rosterItems != null) {
      for (final item in rosterItems) {
        if (item.id == id) return item;
      }
    }
    return null;
  }

  SevaState copyWith({
    DateTime? weekStartDate,
    SevaSection? section,
    DateTime? selectedRosterDay,
    bool clearSelectedRosterDay = false,
    List<SevaAssignment>? assignments,
    List<SevaRequest>? requests,
    List<SevaCompletion>? completions,
    List<SevaCatalogueItem>? catalogue,
    List<SevaSlot>? slots,
    WeeklySevaRoster? roster,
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
      requests: requests ?? this.requests,
      completions: completions ?? this.completions,
      catalogue: catalogue ?? this.catalogue,
      slots: slots ?? this.slots,
      roster: roster ?? this.roster,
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
    final today = AppDateTimeUtils.todayIstDate();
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
    final weekEnd = AppDateTimeUtils.weekEndSunday(weekStart);

    final results = await Future.wait<Object>([
      _repo.fetchMyAssignments(),
      _repo.fetchMyRequests(),
      _repo.fetchMyCompletions(),
      _repo.fetchCatalogue(),
      _repo.fetchSlots(fromDate: weekStart, toDate: weekEnd),
      _repo.fetchWeeklyRoster(weekStart),
    ]);

    final assignmentsResult = results[0] as SevaResult<List<SevaAssignment>>;
    final requestsResult = results[1] as SevaResult<List<SevaRequest>>;
    final completionsResult = results[2] as SevaResult<List<SevaCompletion>>;
    final catalogueResult = results[3] as SevaResult<List<SevaCatalogueItem>>;
    final slotsResult = results[4] as SevaResult<List<SevaSlot>>;
    final rosterResult = results[5] as SevaResult<WeeklySevaRoster>;

    AppFailure? firstFailure;
    for (final res in <SevaResult<dynamic>>[
      assignmentsResult,
      requestsResult,
      completionsResult,
      catalogueResult,
      slotsResult,
      rosterResult,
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
      requests: switch (requestsResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.requests,
      },
      completions: switch (completionsResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.completions,
      },
      catalogue: switch (catalogueResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.catalogue,
      },
      slots: switch (slotsResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.slots,
      },
      roster: switch (rosterResult) {
        SevaSuccess(:final value) => value,
        SevaError() => state.roster,
      },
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

    final result = await _repo.fetchWeeklyRoster(normalized);
    switch (result) {
      case SevaSuccess(:final value):
        state = state.copyWith(
          roster: value,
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

  Future<SevaResult<SevaRequest>> createRequest(
    SevaRequestCreateDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.createRequest(request);
    if (result is SevaSuccess<SevaRequest>) {
      await _refreshRequests();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<SevaResult<SevaRequest>> updateRequest(
    String requestId,
    SevaRequestUpdateDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.updateRequest(requestId, request);
    if (result is SevaSuccess<SevaRequest>) {
      await _refreshRequests();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<SevaResult<void>> withdrawRequest(String requestId) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.withdrawRequest(requestId);
    if (result is SevaSuccess<void>) {
      await _refreshRequests();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<SevaResult<SevaChangeRequest>> createChangeRequest(
    String assignmentId,
    SevaAssignmentChangeRequestCreateDto request,
  ) async {
    state = state.copyWith(isMutating: true);
    final result = await _repo.createChangeRequest(assignmentId, request);
    if (result is SevaSuccess<SevaChangeRequest>) {
      await _refreshAssignmentsAndRoster();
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
      await _refreshAssignmentsCompletionsAndRoster();
    }
    state = state.copyWith(isMutating: false);
    return result;
  }

  Future<void> _refreshRequests() async {
    final res = await _repo.fetchMyRequests();
    if (res is SevaSuccess<List<SevaRequest>>) {
      state = state.copyWith(requests: res.value);
    }
  }

  Future<void> _refreshAssignmentsAndRoster() async {
    final results = await Future.wait<Object>([
      _repo.fetchMyAssignments(),
      _repo.fetchWeeklyRoster(state.weekStartDate),
    ]);
    final assignmentsRes = results[0] as SevaResult<List<SevaAssignment>>;
    final rosterRes = results[1] as SevaResult<WeeklySevaRoster>;
    state = state.copyWith(
      assignments: switch (assignmentsRes) {
        SevaSuccess(:final value) => value,
        SevaError() => state.assignments,
      },
      roster: switch (rosterRes) {
        SevaSuccess(:final value) => value,
        SevaError() => state.roster,
      },
    );
  }

  Future<void> _refreshAssignmentsCompletionsAndRoster() async {
    final results = await Future.wait<Object>([
      _repo.fetchMyAssignments(),
      _repo.fetchMyCompletions(),
      _repo.fetchWeeklyRoster(state.weekStartDate),
    ]);
    final assignmentsRes = results[0] as SevaResult<List<SevaAssignment>>;
    final completionsRes = results[1] as SevaResult<List<SevaCompletion>>;
    final rosterRes = results[2] as SevaResult<WeeklySevaRoster>;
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
}

final sevaControllerProvider =
    NotifierProvider<SevaController, SevaState>(
  SevaController.new,
);

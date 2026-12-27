import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/utils/server_clock.dart';
import '../data/sadhana_dtos.dart';
import '../data/sadhana_repository.dart';
import '../domain/sadhana_models.dart';

class SadhanaWeekState {
  const SadhanaWeekState({
    required this.weekStartDate,
    required this.selectedDate,
    this.week,
    this.summary,
    this.stats,
    this.isLoading = true,
    this.errorMessage,
    this.isOffline = false,
  });

  final DateTime weekStartDate;
  final DateTime selectedDate;
  final SadhanaWeek? week;
  final SadhanaScoreSummary? summary;
  final SadhanaStats? stats;
  final bool isLoading;
  final String? errorMessage;
  final bool isOffline;

  SadhanaEntry? get selectedEntry => week?.entryForDate(selectedDate);

  bool canGoNextWeekFrom(DateTime nowUtc) {
    final currentWeekStart = AppDateTimeUtils.weekStartMonday(
      AppDateTimeUtils.toIstWallClock(nowUtc),
    );
    return weekStartDate.isBefore(currentWeekStart);
  }

  bool get canGoNextWeek => canGoNextWeekFrom(DateTime.now().toUtc());

  SadhanaWeekState copyWith({
    DateTime? weekStartDate,
    DateTime? selectedDate,
    SadhanaWeek? week,
    SadhanaScoreSummary? summary,
    SadhanaStats? stats,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return SadhanaWeekState(
      weekStartDate: weekStartDate ?? this.weekStartDate,
      selectedDate: selectedDate ?? this.selectedDate,
      week: week ?? this.week,
      summary: summary ?? this.summary,
      stats: stats ?? this.stats,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class SadhanaWeekController extends Notifier<SadhanaWeekState> {
  @override
  SadhanaWeekState build() {
    final todayIst = AppDateTimeUtils.todayIstDate();
    final weekStart = AppDateTimeUtils.weekStartMonday(todayIst);
    Future<void>.microtask(() => loadWeek(weekStart, alsoLoadSummary: true));
    return SadhanaWeekState(
      weekStartDate: weekStart,
      selectedDate: todayIst,
    );
  }

  Future<void> loadWeek(
    DateTime weekStartDate, {
    bool alsoLoadSummary = false,
  }) async {
    final normalized = AppDateTimeUtils.weekStartMonday(weekStartDate);
    final selectedInWeek =
        !state.selectedDate.isBefore(normalized) &&
                !state.selectedDate.isAfter(normalized.add(const Duration(days: 6)))
            ? state.selectedDate
            : normalized;

    state = state.copyWith(
      weekStartDate: normalized,
      selectedDate: selectedInWeek,
      isLoading: true,
      clearError: true,
      isOffline: false,
    );

    final repo = ref.read(sadhanaRepositoryProvider);
    final weekResult = await repo.fetchWeek(normalized);
    SadhanaScoreSummary? nextSummary = state.summary;
    SadhanaStats? nextStats = state.stats;

    if (alsoLoadSummary) {
      final summaryResult = await repo.fetchScoreSummary();
      if (summaryResult is SadhanaSuccess<SadhanaScoreSummary>) {
        nextSummary = summaryResult.value;
      }
      if (FeatureFlags.sadhanaStats) {
        final statsResult = await repo.fetchStats();
        if (statsResult is SadhanaSuccess<SadhanaStats?> &&
            statsResult.value != null) {
          nextStats = statsResult.value;
        }
      }
    }

    switch (weekResult) {
      case SadhanaSuccess(:final value):
        state = state.copyWith(
          week: value,
          summary: nextSummary,
          stats: nextStats,
          isLoading: false,
        );
      case SadhanaError(:final failure):
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<void> refresh() =>
      loadWeek(state.weekStartDate, alsoLoadSummary: true);

  void selectDate(DateTime date) {
    state = state.copyWith(
      selectedDate: DateTime(date.year, date.month, date.day),
    );
  }

  Future<void> goPreviousWeek() =>
      loadWeek(state.weekStartDate.subtract(const Duration(days: 7)));

  Future<void> goNextWeek() {
    final nowUtc = ref.read(serverClockProvider).nowUtc();
    if (!state.canGoNextWeekFrom(nowUtc)) return Future<void>.value();
    return loadWeek(state.weekStartDate.add(const Duration(days: 7)));
  }

  Future<SadhanaResult<SadhanaEntry>> createEntry(
    SadhanaEntryCreateRequestDto request,
  ) async {
    final result = await ref.read(sadhanaRepositoryProvider).createEntry(request);
    if (result is SadhanaSuccess<SadhanaEntry>) {
      await loadWeek(state.weekStartDate, alsoLoadSummary: true);
    }
    return result;
  }

  Future<SadhanaResult<SadhanaEntry>> correctEntry(
    String entryId,
    SadhanaEntryCorrectRequestDto request,
  ) async {
    final result = await ref
        .read(sadhanaRepositoryProvider)
        .correctEntry(entryId, request);
    if (result is SadhanaSuccess<SadhanaEntry>) {
      await loadWeek(state.weekStartDate, alsoLoadSummary: true);
    }
    return result;
  }
}

final sadhanaWeekControllerProvider =
    NotifierProvider<SadhanaWeekController, SadhanaWeekState>(
  SadhanaWeekController.new,
);

/// Config-driven Sadhana activity definitions loaded from `GET /sadhana/activities`.
final sadhanaActivitiesProvider =
    FutureProvider<List<SadhanaActivityDefinition>>((ref) async {
  final result = await ref.read(sadhanaRepositoryProvider).fetchActivities();
  return switch (result) {
    SadhanaSuccess(:final value) => value,
    SadhanaError(:final failure) => throw failure,
  };
});

class SadhanaHistoryState {
  const SadhanaHistoryState({
    this.entries = const <SadhanaEntry>[],
    this.stats,
    this.page = 0,
    this.hasNextPage = false,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final List<SadhanaEntry> entries;
  final SadhanaStats? stats;
  final int page;
  final bool hasNextPage;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final bool isOffline;

  SadhanaHistoryState copyWith({
    List<SadhanaEntry>? entries,
    SadhanaStats? stats,
    int? page,
    bool? hasNextPage,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return SadhanaHistoryState(
      entries: entries ?? this.entries,
      stats: stats ?? this.stats,
      page: page ?? this.page,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class SadhanaHistoryController
    extends AutoDisposeNotifier<SadhanaHistoryState> {
  static const int _pageSize = 10;

  @override
  SadhanaHistoryState build() {
    Future<void>.microtask(loadInitial);
    return const SadhanaHistoryState();
  }

  Future<void> loadInitial() async {
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
      isOffline: false,
    );

    final repo = ref.read(sadhanaRepositoryProvider);
    final result = await repo.fetchHistory(
      page: 0,
      size: _pageSize,
    );
    SadhanaStats? nextStats = state.stats;
    if (FeatureFlags.sadhanaStats) {
      final statsRes = await repo.fetchStats();
      if (statsRes is SadhanaSuccess<SadhanaStats?> && statsRes.value != null) {
        nextStats = statsRes.value;
      }
    }

    switch (result) {
      case SadhanaSuccess(:final value):
        state = state.copyWith(
          entries: value.entries,
          stats: nextStats,
          page: value.meta.page,
          hasNextPage: value.meta.hasNextPage,
          isLoading: false,
        );
      case SadhanaError(:final failure):
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasNextPage) return;

    state = state.copyWith(isLoadingMore: true, clearError: true);

    final nextPage = state.page + 1;
    final result = await ref.read(sadhanaRepositoryProvider).fetchHistory(
          page: nextPage,
          size: _pageSize,
        );

    switch (result) {
      case SadhanaSuccess(:final value):
        state = state.copyWith(
          entries: <SadhanaEntry>[...state.entries, ...value.entries],
          page: value.meta.page,
          hasNextPage: value.meta.hasNextPage,
          isLoadingMore: false,
        );
      case SadhanaError(:final failure):
        state = state.copyWith(
          isLoadingMore: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }
}

final sadhanaHistoryControllerProvider =
    AutoDisposeNotifierProvider<SadhanaHistoryController, SadhanaHistoryState>(
  SadhanaHistoryController.new,
);

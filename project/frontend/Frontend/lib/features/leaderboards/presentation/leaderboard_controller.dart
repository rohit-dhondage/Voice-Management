import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/session/session_controller.dart';
import '../../../core/utils/date_time_utils.dart';
import '../data/leaderboard_repository.dart';
import '../data/mock_leaderboard_repository.dart';
import '../domain/leaderboard_models.dart';

class LeaderboardState {
  const LeaderboardState({
    required this.weekStartDate,
    required this.monthDate,
    this.scope = LeaderboardScope.group,
    this.period = LeaderboardPeriod.weekly,
    this.selectedGroupId = 'grp-arjuna',
    this.showFullRankings = false,
    this.board,
    this.entries = const <LeaderboardEntry>[],
    this.mySummary,
    this.page = 0,
    this.hasNextPage = false,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.errorMessage,
    this.isOffline = false,
  });

  final DateTime weekStartDate;
  final DateTime monthDate;
  final LeaderboardScope scope;
  final LeaderboardPeriod period;
  final String selectedGroupId;
  final bool showFullRankings;
  final LeaderboardBoard? board;
  final List<LeaderboardEntry> entries;
  final MyLeaderboardSummary? mySummary;
  final int page;
  final bool hasNextPage;
  final bool isLoading;
  final bool isLoadingMore;
  final String? errorMessage;
  final bool isOffline;

  String get monthApiParam => AppDateTimeUtils.formatMonthForApi(monthDate);

  bool get canGoNextWeek {
    final lastLockedWeekStart = AppDateTimeUtils.weekStartMonday(
      AppDateTimeUtils.todayIstDate(),
    ).subtract(const Duration(days: 7));
    return weekStartDate.isBefore(lastLockedWeekStart);
  }

  bool get canGoNextMonth {
    final now = AppDateTimeUtils.todayIstDate();
    return monthDate.year < now.year ||
        (monthDate.year == now.year && monthDate.month < now.month);
  }

  LeaderboardState copyWith({
    DateTime? weekStartDate,
    DateTime? monthDate,
    LeaderboardScope? scope,
    LeaderboardPeriod? period,
    String? selectedGroupId,
    bool? showFullRankings,
    LeaderboardBoard? board,
    List<LeaderboardEntry>? entries,
    MyLeaderboardSummary? mySummary,
    int? page,
    bool? hasNextPage,
    bool? isLoading,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
    bool? isOffline,
  }) {
    return LeaderboardState(
      weekStartDate: weekStartDate ?? this.weekStartDate,
      monthDate: monthDate ?? this.monthDate,
      scope: scope ?? this.scope,
      period: period ?? this.period,
      selectedGroupId: selectedGroupId ?? this.selectedGroupId,
      showFullRankings: showFullRankings ?? this.showFullRankings,
      board: board ?? this.board,
      entries: entries ?? this.entries,
      mySummary: mySummary ?? this.mySummary,
      page: page ?? this.page,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isOffline: isOffline ?? this.isOffline,
    );
  }
}

class LeaderboardController extends Notifier<LeaderboardState> {
  static const int _pageSize = 10;

  @override
  LeaderboardState build() {
    final todayIst = AppDateTimeUtils.todayIstDate();
    final lastCompletedWeek =
        AppDateTimeUtils.weekStartMonday(todayIst).subtract(
      const Duration(days: 7),
    );
    final monthStart = DateTime(todayIst.year, todayIst.month, 1);

    final user = ref.watch(currentUserProvider);
    final defaultGroupId = MockLeaderboardRepository.groups
            .where((g) => g.name.toLowerCase() == user?.groupName.toLowerCase())
            .map((g) => g.id)
            .firstOrNull ??
        'grp-arjuna';

    Future<void>.microtask(() => load(alsoLoadMySummary: true));

    return LeaderboardState(
      weekStartDate: lastCompletedWeek,
      monthDate: monthStart,
      selectedGroupId: defaultGroupId,
    );
  }

  bool get _canViewFull => ref.read(currentUserProvider)?.isPreacher ?? false;

  Future<LeaderboardResult<LeaderboardBoard>> _fetchBoard({
    required bool full,
    required int page,
  }) {
    final repo = ref.read(leaderboardRepositoryProvider);
    final effectiveFull = full && _canViewFull;

    return switch ((state.period, state.scope)) {
      (LeaderboardPeriod.weekly, LeaderboardScope.group) =>
        repo.fetchWeeklyGroup(
          groupId: state.selectedGroupId,
          weekStartDate: state.weekStartDate,
          full: effectiveFull,
          page: page,
          size: _pageSize,
        ),
      (LeaderboardPeriod.weekly, LeaderboardScope.combined) =>
        repo.fetchWeeklyCombined(
          weekStartDate: state.weekStartDate,
          full: effectiveFull,
          page: page,
          size: _pageSize,
        ),
      (LeaderboardPeriod.monthly, LeaderboardScope.group) =>
        repo.fetchMonthlyGroup(
          groupId: state.selectedGroupId,
          month: state.monthApiParam,
          full: effectiveFull,
          page: page,
          size: _pageSize,
        ),
      (LeaderboardPeriod.monthly, LeaderboardScope.combined) =>
        repo.fetchMonthlyCombined(
          month: state.monthApiParam,
          full: effectiveFull,
          page: page,
          size: _pageSize,
        ),
    };
  }

  Future<void> load({bool alsoLoadMySummary = false}) async {
    state = state.copyWith(
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
      isOffline: false,
    );

    final boardResult = await _fetchBoard(
      full: state.showFullRankings,
      page: 0,
    );

    MyLeaderboardSummary? nextSummary = state.mySummary;
    if (alsoLoadMySummary) {
      final summaryResult =
          await ref.read(leaderboardRepositoryProvider).fetchMyRankings();
      if (summaryResult is LeaderboardSuccess<MyLeaderboardSummary>) {
        nextSummary = summaryResult.value;
      }
    }

    switch (boardResult) {
      case LeaderboardSuccess(:final value):
        state = state.copyWith(
          board: value,
          entries: value.entries,
          mySummary: nextSummary,
          page: value.meta?.page ?? 0,
          hasNextPage: value.meta?.hasNextPage ?? false,
          isLoading: false,
        );
      case LeaderboardError(:final failure):
        state = state.copyWith(
          isLoading: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<void> loadMore() async {
    if (!state.showFullRankings ||
        !_canViewFull ||
        state.isLoading ||
        state.isLoadingMore ||
        !state.hasNextPage) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);
    final result = await _fetchBoard(full: true, page: state.page + 1);

    switch (result) {
      case LeaderboardSuccess(:final value):
        state = state.copyWith(
          board: value,
          entries: <LeaderboardEntry>[...state.entries, ...value.entries],
          page: value.meta?.page ?? state.page + 1,
          hasNextPage: value.meta?.hasNextPage ?? false,
          isLoadingMore: false,
        );
      case LeaderboardError(:final failure):
        state = state.copyWith(
          isLoadingMore: false,
          errorMessage: failure.message,
          isOffline: failure.isOffline,
        );
    }
  }

  Future<void> refresh() => load(alsoLoadMySummary: true);

  Future<void> setScope(LeaderboardScope scope) {
    if (state.scope == scope) return Future<void>.value();
    state = state.copyWith(scope: scope);
    return load();
  }

  Future<void> setPeriod(LeaderboardPeriod period) {
    if (state.period == period) return Future<void>.value();
    state = state.copyWith(period: period);
    return load();
  }

  Future<void> setGroup(String groupId) {
    if (state.selectedGroupId == groupId) return Future<void>.value();
    state = state.copyWith(selectedGroupId: groupId);
    return load();
  }

  Future<void> toggleFullRankings(bool value) {
    if (!_canViewFull || state.showFullRankings == value) {
      return Future<void>.value();
    }
    state = state.copyWith(showFullRankings: value);
    return load();
  }

  Future<void> goPreviousPeriod() {
    if (state.period == LeaderboardPeriod.weekly) {
      state = state.copyWith(
        weekStartDate: state.weekStartDate.subtract(const Duration(days: 7)),
      );
    } else {
      state = state.copyWith(
        monthDate: DateTime(state.monthDate.year, state.monthDate.month - 1, 1),
      );
    }
    return load();
  }

  Future<void> goNextPeriod() {
    if (state.period == LeaderboardPeriod.weekly) {
      if (!state.canGoNextWeek) return Future<void>.value();
      state = state.copyWith(
        weekStartDate: state.weekStartDate.add(const Duration(days: 7)),
      );
    } else {
      if (!state.canGoNextMonth) return Future<void>.value();
      state = state.copyWith(
        monthDate: DateTime(state.monthDate.year, state.monthDate.month + 1, 1),
      );
    }
    return load();
  }
}

final leaderboardControllerProvider =
    NotifierProvider<LeaderboardController, LeaderboardState>(
  LeaderboardController.new,
);

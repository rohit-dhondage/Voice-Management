import '../../../core/network/api_response.dart';
import '../../../core/utils/date_time_utils.dart';
import '../domain/leaderboard_models.dart';
import 'leaderboard_repository.dart';

/// Deterministic mock implementing confirmed leaderboard rules (`BR-001`–`BR-020`):
/// - Competition ranking (`1, 2, 2, 4, 5`) — equal scores share exact rank.
/// - Secondary display order by `uniqueId` without altering rank.
/// - Top 5 by default (includes ALL tied entries crossing rank 5!).
/// - Monthly Option A: average of permanently locked weeks only (current
///   incomplete week excluded; 0-week devotees receive no artificial zero).
class MockLeaderboardRepository implements LeaderboardRepository {
  MockLeaderboardRepository({
    this.simulatedDelay = const Duration(milliseconds: 350),
  });

  final Duration simulatedDelay;

  static const List<LeaderboardGroupOption> groups = <LeaderboardGroupOption>[
    LeaderboardGroupOption(id: 'grp-nakula', name: 'Nakula'),
    LeaderboardGroupOption(id: 'grp-arjuna', name: 'Arjuna'),
    LeaderboardGroupOption(id: 'grp-bhima', name: 'Bhima'),
    LeaderboardGroupOption(id: 'grp-yudhishtir', name: 'Yudhishtir'),
  ];

  static const List<_SeedDevotee> _seed = <_SeedDevotee>[
    _SeedDevotee('u-1', 'GGD-00001', 'Abhijit Pr', 'grp-yudhishtir', 'Yudhishtir', 94.5, 92.0),
    _SeedDevotee('u-2', 'GGD-00002', 'Ravi Pr', 'grp-yudhishtir', 'Yudhishtir', 91.0, 89.5),
    _SeedDevotee('u-3', 'GGD-00003', 'Sanket Pr', 'grp-yudhishtir', 'Yudhishtir', 91.0, 88.0),
    _SeedDevotee('u-4', 'GGD-00004', 'Ujjwal Pr', 'grp-yudhishtir', 'Yudhishtir', 86.0, 85.0),
    _SeedDevotee('u-5', 'GGD-00005', 'Siddharth Pr', 'grp-bhima', 'Bhima', 89.0, 87.5),
    _SeedDevotee('u-6', 'GGD-00006', 'Shravan Pr', 'grp-bhima', 'Bhima', 86.0, 84.5),
    _SeedDevotee('u-7', 'GGD-00007', 'Devendra Pr', 'grp-bhima', 'Bhima', 82.0, 80.0),
    _SeedDevotee('u-8', 'GGD-00008', 'Raj Pr', 'grp-bhima', 'Bhima', 79.5, 78.0),
    _SeedDevotee('u-9', 'GGD-00009', 'Suraj Pr', 'grp-arjuna', 'Arjuna', 88.0, 86.0),
    _SeedDevotee('u-10', 'GGD-00010', 'Parikshit Pr', 'grp-arjuna', 'Arjuna', 88.0, 84.0),
    _SeedDevotee('u-11', 'GGD-00011', 'Utkarsh Pr', 'grp-arjuna', 'Arjuna', 83.5, 81.5),
    _SeedDevotee('u-12', 'GGD-00012', 'Mock Devotee', 'grp-arjuna', 'Arjuna', 80.0, 79.0),
    _SeedDevotee('u-13', 'GGD-00013', 'Yashdeep Pr', 'grp-arjuna', 'Arjuna', 77.0, 76.5),
    _SeedDevotee('u-14', 'GGD-00014', 'Sumit Pr', 'grp-arjuna', 'Arjuna', 77.0, 75.0),
    _SeedDevotee('u-15', 'GGD-00015', 'Aditya Pr', 'grp-arjuna', 'Arjuna', 74.0, 72.5),
    _SeedDevotee('u-16', 'GGD-00016', 'Aryan Pr', 'grp-nakula', 'Nakula', 86.0, 83.0),
    _SeedDevotee('u-17', 'GGD-00017', 'Piyush Pr', 'grp-nakula', 'Nakula', 81.0, 79.5),
    _SeedDevotee('u-18', 'GGD-00018', 'Darshan Pr', 'grp-nakula', 'Nakula', 78.0, 77.0),
    _SeedDevotee('u-19', 'GGD-00019', 'Tirthesh Pr', 'grp-nakula', 'Nakula', 76.0, 74.0),
    _SeedDevotee('u-20', 'GGD-00020', 'Rishuraj Pr', 'grp-nakula', 'Nakula', 76.0, 73.0),
    _SeedDevotee('u-21', 'GGD-00021', 'Nileshwar Pr', 'grp-nakula', 'Nakula', 72.0, 71.0),
  ];

  Future<void> _delay() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }
  }

  /// Applies standard competition ranking (`1, 2, 2, 4, 5`) with stable
  /// secondary display ordering by `uniqueId`.
  List<LeaderboardEntry> _rankEntries({
    required List<_SeedDevotee> source,
    required bool monthly,
    required double periodOffset,
  }) {
    final scored = source
        .map(
          (d) => (
            devotee: d,
            score: ((monthly ? d.monthlyBase : d.weeklyBase) + periodOffset)
                .clamp(0.0, 100.0),
          ),
        )
        .toList()
      ..sort((a, b) {
        final scoreCmp = b.score.compareTo(a.score);
        if (scoreCmp != 0) return scoreCmp;
        return a.devotee.uniqueId.compareTo(b.devotee.uniqueId);
      });

    final ranked = <LeaderboardEntry>[];
    double? prevScore;
    var currentRank = 0;

    for (var i = 0; i < scored.length; i++) {
      final row = scored[i];
      if (prevScore == null || row.score != prevScore) {
        currentRank = i + 1;
        prevScore = row.score;
      }
      ranked.add(
        LeaderboardEntry(
          rank: currentRank,
          userId: row.devotee.userId,
          uniqueId: row.devotee.uniqueId,
          devoteeName: row.devotee.name,
          groupId: row.devotee.groupId,
          groupName: row.devotee.groupName,
          score: double.parse(row.score.toStringAsFixed(1)),
        ),
      );
    }

    return ranked;
  }

  LeaderboardBoard _buildBoard({
    required RankingType type,
    required String periodLabel,
    String? groupId,
    required bool monthly,
    required bool full,
    required int page,
    required int size,
    double periodOffset = 0,
  }) {
    final filtered = groupId == null
        ? _seed
        : _seed.where((d) => d.groupId == groupId).toList(growable: false);
    final ranked = _rankEntries(
      source: filtered,
      monthly: monthly,
      periodOffset: periodOffset,
    );

    if (!full) {
      // Top 5 by default; include ALL devotees sharing rank <= 5 if a tie crosses 5.
      final topFive = ranked.where((e) => e.rank <= 5).toList(growable: false);
      return LeaderboardBoard(
        rankingType: type,
        periodLabel: periodLabel,
        groupId: groupId,
        entries: topFive,
      );
    }

    final start = (page * size).clamp(0, ranked.length);
    final end = (start + size).clamp(0, ranked.length);
    final slice = ranked.sublist(start, end);
    final totalPages = ranked.isEmpty ? 0 : ((ranked.length - 1) ~/ size) + 1;

    return LeaderboardBoard(
      rankingType: type,
      periodLabel: periodLabel,
      groupId: groupId,
      entries: slice,
      meta: PaginationMeta(
        page: page,
        size: size,
        totalElements: ranked.length,
        totalPages: totalPages,
      ),
    );
  }

  String _formatPeriodWeek(DateTime? weekStartDate) {
    final start = AppDateTimeUtils.weekStartMonday(
      weekStartDate ??
          AppDateTimeUtils.todayIstDate().subtract(const Duration(days: 7)),
    );
    return AppDateTimeUtils.formatWeekRange(start);
  }

  String _formatPeriodMonth(String? month) {
    if (month != null && RegExp(r'^\d{4}-\d{2}$').hasMatch(month)) {
      final parts = month.split('-');
      final dt = DateTime(int.parse(parts[0]), int.parse(parts[1]), 1);
      return AppDateTimeUtils.formatMonthFriendly(dt);
    }
    return AppDateTimeUtils.formatMonthFriendly(AppDateTimeUtils.todayIstDate());
  }

  double _weekOffset(DateTime? weekStartDate) {
    if (weekStartDate == null) return 0;
    return (weekStartDate.day % 3) * 0.5 - 0.5;
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyGroup({
    String? groupId,
    DateTime? weekStartDate,
    bool full = false,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    final targetGroup = groupId ?? 'grp-arjuna';
    return LeaderboardSuccess<LeaderboardBoard>(
      _buildBoard(
        type: RankingType.weeklyGroup,
        periodLabel: _formatPeriodWeek(weekStartDate),
        groupId: targetGroup,
        monthly: false,
        full: full,
        page: page,
        size: size,
        periodOffset: _weekOffset(weekStartDate),
      ),
    );
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyCombined({
    DateTime? weekStartDate,
    bool full = false,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    return LeaderboardSuccess<LeaderboardBoard>(
      _buildBoard(
        type: RankingType.weeklyCombined,
        periodLabel: _formatPeriodWeek(weekStartDate),
        monthly: false,
        full: full,
        page: page,
        size: size,
        periodOffset: _weekOffset(weekStartDate),
      ),
    );
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyGroup({
    String? groupId,
    String? month,
    bool full = false,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    final targetGroup = groupId ?? 'grp-arjuna';
    return LeaderboardSuccess<LeaderboardBoard>(
      _buildBoard(
        type: RankingType.monthlyGroup,
        periodLabel: _formatPeriodMonth(month),
        groupId: targetGroup,
        monthly: true,
        full: full,
        page: page,
        size: size,
      ),
    );
  }

  @override
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyCombined({
    String? month,
    bool full = false,
    int page = 0,
    int size = 20,
  }) async {
    await _delay();
    return LeaderboardSuccess<LeaderboardBoard>(
      _buildBoard(
        type: RankingType.monthlyCombined,
        periodLabel: _formatPeriodMonth(month),
        monthly: true,
        full: full,
        page: page,
        size: size,
      ),
    );
  }

  @override
  Future<LeaderboardResult<MyLeaderboardSummary>> fetchMyRankings() async {
    await _delay();
    final wg = _rankEntries(
      source: _seed.where((d) => d.groupId == 'grp-arjuna').toList(),
      monthly: false,
      periodOffset: 0,
    ).where((e) => e.uniqueId == 'GGD-00012').firstOrNull;
    final wc = _rankEntries(
      source: _seed,
      monthly: false,
      periodOffset: 0,
    ).where((e) => e.uniqueId == 'GGD-00012').firstOrNull;
    final mg = _rankEntries(
      source: _seed.where((d) => d.groupId == 'grp-arjuna').toList(),
      monthly: true,
      periodOffset: 0,
    ).where((e) => e.uniqueId == 'GGD-00012').firstOrNull;
    final mc = _rankEntries(
      source: _seed,
      monthly: true,
      periodOffset: 0,
    ).where((e) => e.uniqueId == 'GGD-00012').firstOrNull;

    return LeaderboardSuccess<MyLeaderboardSummary>(
      MyLeaderboardSummary(
        weeklyGroupRank: wg,
        weeklyCombinedRank: wc,
        monthlyGroupRank: mg,
        monthlyCombinedRank: mc,
      ),
    );
  }
}

class _SeedDevotee {
  const _SeedDevotee(
    this.userId,
    this.uniqueId,
    this.name,
    this.groupId,
    this.groupName,
    this.weeklyBase,
    this.monthlyBase,
  );

  final String userId;
  final String uniqueId;
  final String name;
  final String groupId;
  final String groupName;
  final double weeklyBase;
  final double monthlyBase;
}

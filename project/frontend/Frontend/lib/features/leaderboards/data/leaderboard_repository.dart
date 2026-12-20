import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/leaderboard_models.dart';
import 'mock_leaderboard_repository.dart';

/// Repository contract matching the Leaderboards module in `openapi.yaml` (v0.2.0).
///
/// NOTE: `metricType` (`PERCENTAGE` | `CONSISTENCY`) is intentionally omitted
/// until added to `openapi.yaml`.
abstract interface class LeaderboardRepository {
  /// `GET /leaderboards/weekly/group`
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyGroup({
    String? groupId,
    DateTime? weekStartDate,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/weekly/combined`
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyCombined({
    DateTime? weekStartDate,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/monthly/group`
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyGroup({
    String? groupId,
    String? month,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/monthly/combined`
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyCombined({
    String? month,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/me`
  Future<LeaderboardResult<MyLeaderboardSummary>> fetchMyRankings();
}

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>((ref) {
  return MockLeaderboardRepository();
});

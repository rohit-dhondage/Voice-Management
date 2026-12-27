import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_env.dart';
import '../../../core/network/dio_client.dart';
import '../domain/leaderboard_models.dart';
import 'dio_leaderboard_repository.dart';
import 'mock_leaderboard_repository.dart';

/// Repository contract matching the Leaderboards module in `openapi.yaml` (v0.4.0).
abstract interface class LeaderboardRepository {
  /// `GET /leaderboards/weekly/group`
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyGroup({
    String? groupId,
    DateTime? weekStartDate,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/weekly/combined`
  Future<LeaderboardResult<LeaderboardBoard>> fetchWeeklyCombined({
    DateTime? weekStartDate,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/monthly/group`
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyGroup({
    String? groupId,
    String? month,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/monthly/combined`
  Future<LeaderboardResult<LeaderboardBoard>> fetchMonthlyCombined({
    String? month,
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
    bool full = false,
    int page = 0,
    int size = 20,
  });

  /// `GET /leaderboards/me?metricType=`
  Future<LeaderboardResult<MyLeaderboardSummary>> fetchMyRankings({
    LeaderboardMetricType metricType = LeaderboardMetricType.percentage,
  });
}

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>((ref) {
  if (AppEnv.useMock) {
    return MockLeaderboardRepository();
  }
  return DioLeaderboardRepository(ref.watch(dioProvider));
});

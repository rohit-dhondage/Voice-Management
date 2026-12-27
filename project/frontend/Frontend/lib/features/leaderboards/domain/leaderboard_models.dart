import '../../../core/network/api_response.dart';
import '../../../core/network/app_failure.dart';

/// Exact enum from `LeaderboardData.rankingType` in `openapi.yaml` (v0.4.0).
enum RankingType {
  weeklyGroup('WEEKLY_GROUP'),
  weeklyCombined('WEEKLY_COMBINED'),
  monthlyGroup('MONTHLY_GROUP'),
  monthlyCombined('MONTHLY_COMBINED');

  const RankingType(this.apiValue);

  final String apiValue;

  static RankingType fromApi(String value) {
    return RankingType.values.firstWhere(
      (r) => r.apiValue == value,
      orElse: () => RankingType.weeklyGroup,
    );
  }
}

/// Exact enum for `metricType` query parameter in `openapi.yaml` (v0.4.0).
enum LeaderboardMetricType {
  percentage('PERCENTAGE', 'Percentage'),
  consistency('CONSISTENCY', 'Consistency');

  const LeaderboardMetricType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static LeaderboardMetricType fromApi(String value) {
    return LeaderboardMetricType.values.firstWhere(
      (m) => m.apiValue == value,
      orElse: () => LeaderboardMetricType.percentage,
    );
  }
}

enum LeaderboardScope {
  group('My Group'),
  combined('Combined');

  const LeaderboardScope(this.label);

  final String label;
}

enum LeaderboardPeriod {
  weekly('Weekly'),
  monthly('Monthly');

  const LeaderboardPeriod(this.label);

  final String label;
}

/// Exact fields allowed on leaderboards (SRS 6 privacy + SRS 10.4 + OpenAPI v0.4.0).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.uniqueId,
    required this.devoteeName,
    required this.groupId,
    required this.groupName,
    required this.score,
  });

  final int rank;
  final String userId;
  final String uniqueId;
  final String devoteeName;
  final String groupId;
  final String groupName;
  final double score;
}

class LeaderboardBoard {
  const LeaderboardBoard({
    required this.rankingType,
    required this.periodLabel,
    this.groupId,
    required this.entries,
    this.meta,
  });

  final RankingType rankingType;
  final String periodLabel;
  final String? groupId;
  final List<LeaderboardEntry> entries;
  final PaginationMeta? meta;
}

class MyLeaderboardSummary {
  const MyLeaderboardSummary({
    this.weeklyGroupRank,
    this.weeklyCombinedRank,
    this.monthlyGroupRank,
    this.monthlyCombinedRank,
  });

  final LeaderboardEntry? weeklyGroupRank;
  final LeaderboardEntry? weeklyCombinedRank;
  final LeaderboardEntry? monthlyGroupRank;
  final LeaderboardEntry? monthlyCombinedRank;
}

sealed class LeaderboardResult<T> {
  const LeaderboardResult();
}

final class LeaderboardSuccess<T> extends LeaderboardResult<T> {
  const LeaderboardSuccess(this.value);

  final T value;
}

final class LeaderboardError<T> extends LeaderboardResult<T> {
  const LeaderboardError(this.failure);

  final AppFailure failure;
}

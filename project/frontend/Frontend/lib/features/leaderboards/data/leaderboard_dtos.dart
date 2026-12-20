import '../../../core/network/api_response.dart';
import '../domain/leaderboard_models.dart';

/// DTO matching `LeaderboardEntry` in `openapi.yaml` (v0.2.0).
class LeaderboardEntryDto {
  const LeaderboardEntryDto({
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

  factory LeaderboardEntryDto.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntryDto(
      rank: json['rank'] as int,
      userId: json['userId'] as String,
      uniqueId: json['uniqueId'] as String,
      devoteeName: json['devoteeName'] as String,
      groupId: json['groupId'] as String,
      groupName: json['groupName'] as String,
      score: (json['score'] as num).toDouble(),
    );
  }

  LeaderboardEntry toDomain() => LeaderboardEntry(
        rank: rank,
        userId: userId,
        uniqueId: uniqueId,
        devoteeName: devoteeName,
        groupId: groupId,
        groupName: groupName,
        score: score,
      );
}

/// DTO matching `LeaderboardData` in `openapi.yaml` (v0.2.0).
class LeaderboardDataDto {
  const LeaderboardDataDto({
    required this.rankingType,
    required this.periodLabel,
    this.groupId,
    required this.entries,
  });

  final String rankingType;
  final String periodLabel;
  final String? groupId;
  final List<LeaderboardEntryDto> entries;

  factory LeaderboardDataDto.fromJson(Map<String, dynamic> json) {
    final rawEntries = json['entries'] as List<dynamic>? ?? const <dynamic>[];
    return LeaderboardDataDto(
      rankingType: json['rankingType'] as String,
      periodLabel: json['periodLabel'] as String,
      groupId: json['groupId'] as String?,
      entries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(LeaderboardEntryDto.fromJson)
          .toList(growable: false),
    );
  }

  LeaderboardBoard toDomain({PaginationMeta? meta}) => LeaderboardBoard(
        rankingType: RankingType.fromApi(rankingType),
        periodLabel: periodLabel,
        groupId: groupId,
        entries: entries.map((e) => e.toDomain()).toList(growable: false),
        meta: meta,
      );
}

/// DTO matching `MyLeaderboardData` in `openapi.yaml` (v0.2.0).
class MyLeaderboardDataDto {
  const MyLeaderboardDataDto({
    this.weeklyGroupRank,
    this.weeklyCombinedRank,
    this.monthlyGroupRank,
    this.monthlyCombinedRank,
  });

  final LeaderboardEntryDto? weeklyGroupRank;
  final LeaderboardEntryDto? weeklyCombinedRank;
  final LeaderboardEntryDto? monthlyGroupRank;
  final LeaderboardEntryDto? monthlyCombinedRank;

  factory MyLeaderboardDataDto.fromJson(Map<String, dynamic> json) {
    LeaderboardEntryDto? parseEntry(String key) {
      final raw = json[key];
      return raw is Map<String, dynamic>
          ? LeaderboardEntryDto.fromJson(raw)
          : null;
    }

    return MyLeaderboardDataDto(
      weeklyGroupRank: parseEntry('weeklyGroupRank'),
      weeklyCombinedRank: parseEntry('weeklyCombinedRank'),
      monthlyGroupRank: parseEntry('monthlyGroupRank'),
      monthlyCombinedRank: parseEntry('monthlyCombinedRank'),
    );
  }

  MyLeaderboardSummary toDomain() => MyLeaderboardSummary(
        weeklyGroupRank: weeklyGroupRank?.toDomain(),
        weeklyCombinedRank: weeklyCombinedRank?.toDomain(),
        monthlyGroupRank: monthlyGroupRank?.toDomain(),
        monthlyCombinedRank: monthlyCombinedRank?.toDomain(),
      );
}

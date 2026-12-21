package com.sadhana.leaderboard.dto;

public record MyLeaderboardResponse(
        LeaderboardEntryResponse weeklyGroupRank,
        LeaderboardEntryResponse weeklyCombinedRank,
        LeaderboardEntryResponse monthlyGroupRank,
        LeaderboardEntryResponse monthlyCombinedRank
) {
}

package com.sadhana.leaderboard.dto;

import java.util.UUID;

/**
 * Single ranked row in a leaderboard view.
 */
public record LeaderboardEntryResponse(
        int rank,
        UUID userId,
        String uniqueId,
        String devoteeName,
        UUID groupId,
        String groupName,
        double score
) {
}

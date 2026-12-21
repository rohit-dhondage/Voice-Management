package com.sadhana.leaderboard.dto;

import java.util.List;
import java.util.UUID;

public record LeaderboardResponse(
        String rankingType,
        String periodLabel,
        UUID groupId,
        List<LeaderboardEntryResponse> entries
) {
}

package com.sadhana.sadhana.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

public record SadhanaWeekResponse(
        LocalDate weekStartDate,
        LocalDate weekEndDate,
        boolean locked,
        Instant lockedAt,
        double weeklyTotalScore,
        double finalWeeklyPercentage,
        String configVersion,
        List<CategoryScoreSummaryResponse> categorySummaries,
        List<WeeklyTargetProgressResponse> weeklyTargetProgress,
        List<SadhanaEntryResponse> entries
) {
}

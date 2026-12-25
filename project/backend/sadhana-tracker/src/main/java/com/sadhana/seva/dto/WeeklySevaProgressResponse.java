package com.sadhana.seva.dto;

import java.time.LocalDate;

/**
 * Devotee's weekly Seva minimum progress (with 4-day On Break skip rule).
 */
public record WeeklySevaProgressResponse(
        LocalDate weekStartDate,
        LocalDate weekEndDate,
        int minimumRequired,
        int completedOrReportedCount,
        int breakDaysInWeek,
        boolean minimumSkippedDueToBreak,
        int remainingRequired
) {
}

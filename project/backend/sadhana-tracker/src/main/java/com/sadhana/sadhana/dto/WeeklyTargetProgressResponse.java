package com.sadhana.sadhana.dto;

/**
 * Weekly target progress for cumulative weekly Sadhana activities.
 */
public record WeeklyTargetProgressResponse(
        String activityCode,
        String activityName,
        double actualValue,
        double targetValue,
        double earnedMarks,
        double maxMarks
) {
}

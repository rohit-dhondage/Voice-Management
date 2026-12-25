package com.sadhana.sadhana.dto;

/**
 * Category-level Sadhana score summary (Body, Soul, Studies & Cleanliness).
 */
public record CategoryScoreSummaryResponse(
        String category,
        double earnedMarks,
        double maxMarks,
        double percentage
) {
}

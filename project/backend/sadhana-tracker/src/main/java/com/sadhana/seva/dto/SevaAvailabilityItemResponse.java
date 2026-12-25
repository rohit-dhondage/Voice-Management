package com.sadhana.seva.dto;

import java.util.UUID;

/**
 * Availability snapshot for a Seva on a specific date.
 */
public record SevaAvailabilityItemResponse(
        UUID sevaId,
        String sevaName,
        String description,
        int capacityPerDay,
        int bookedCount,
        int remainingSpots,
        boolean availableToBook,
        boolean bookedByMe,
        boolean frequencyLimitReached,
        boolean custom
) {
}

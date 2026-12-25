package com.sadhana.admin.dto;

import java.time.Instant;
import java.util.UUID;

public record AdminRequestItemResponse(
        UUID id,
        String requestType,
        UUID userId,
        String userName,
        UUID centreId,
        String status,
        long ageDays,
        boolean overrideEligible,
        String eligibilityReason,
        Instant createdAt
) {
}

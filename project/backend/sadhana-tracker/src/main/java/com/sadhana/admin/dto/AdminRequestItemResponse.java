package com.sadhana.admin.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record AdminRequestItemResponse(
        UUID id,
        String requestType,
        UUID userId,
        String userName,
        UUID centreId,
        String status,
        long ageDays,
        OverrideEligibility overrideEligibility,
        Instant createdAt
) {
    public record OverrideEligibility(
            boolean eligible,
            String reason,
            long ageDays,
            long slaDays,
            List<String> currentApprovers
    ) {
    }
}

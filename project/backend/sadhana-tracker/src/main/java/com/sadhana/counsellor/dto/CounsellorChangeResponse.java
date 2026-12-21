package com.sadhana.counsellor.dto;

import java.time.Instant;
import java.util.UUID;

public record CounsellorChangeResponse(
        UUID id,
        UUID devoteeId,
        UUID currentCounsellorId,
        UUID requestedCounsellorId,
        String requestedCounsellorName,
        String status,
        String reason,
        String decisionReason,
        Instant createdAt,
        Instant updatedAt
) {
}

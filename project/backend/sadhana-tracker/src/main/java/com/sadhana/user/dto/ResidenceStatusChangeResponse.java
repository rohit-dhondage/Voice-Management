package com.sadhana.user.dto;

import java.time.Instant;
import java.util.UUID;

public record ResidenceStatusChangeResponse(
        UUID id,
        UUID userId,
        String previousStatus,
        String requestedStatus,
        String status,
        String reason,
        String decisionReason,
        Instant reviewedAt,
        Instant createdAt
) {
}

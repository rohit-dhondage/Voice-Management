package com.sadhana.centre.dto;

import java.time.Instant;
import java.util.UUID;

public record CentreTransferResponse(
        UUID id,
        UUID userId,
        UUID sourceCentreId,
        UUID destinationCentreId,
        String status,
        String reason,
        String decisionReason,
        Instant createdAt
) {
}

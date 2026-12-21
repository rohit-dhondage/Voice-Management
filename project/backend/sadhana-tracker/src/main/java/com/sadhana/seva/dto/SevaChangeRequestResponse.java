package com.sadhana.seva.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public record SevaChangeRequestResponse(
        UUID id,
        UUID assignmentId,
        UUID devoteeId,
        UUID requestedSlotId,
        LocalDate requestedDate,
        String status,
        String reason,
        String decisionReason,
        Instant createdAt
) {
}

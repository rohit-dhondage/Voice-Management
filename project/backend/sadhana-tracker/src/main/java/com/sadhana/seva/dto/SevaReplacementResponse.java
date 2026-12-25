package com.sadhana.seva.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/**
 * Devotee-to-devotee Seva replacement request DTO.
 */
public record SevaReplacementResponse(
        UUID id,
        UUID assignmentId,
        UUID sevaId,
        String sevaName,
        LocalDate sevaDate,
        UUID requesterId,
        String requesterName,
        UUID targetUserId,
        String targetUserName,
        String status,
        String reason,
        String decisionReason,
        Instant reviewedAt,
        Instant createdAt
) {
}

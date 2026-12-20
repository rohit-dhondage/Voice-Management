package com.sadhana.user.dto;

import java.time.Instant;
import java.util.UUID;

/**
 * Audit history item for user profile and membership changes.
 */
public record AuditHistoryItemResponse(
        UUID id,
        String action,
        UUID actorId,
        String actorName,
        String previousValue,
        String newValue,
        String reason,
        Instant timestamp
) {
}

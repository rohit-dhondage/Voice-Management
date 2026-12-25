package com.sadhana.seva.dto;

import java.util.UUID;

/**
 * Eligible devotee candidate for Seva replacement.
 */
public record ReplacementCandidateResponse(
        UUID userId,
        String uniqueId,
        String fullName,
        String groupName
) {
}

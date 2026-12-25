package com.sadhana.centre.dto;

import java.util.UUID;

/**
 * Summary representation of a VOICE centre.
 */
public record CentreSummaryResponse(
        UUID id,
        String name,
        Boolean hasActiveHeadPreacher
) {
    public CentreSummaryResponse(UUID id, String name) {
        this(id, name, null);
    }
}

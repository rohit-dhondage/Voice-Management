package com.sadhana.centre.dto;

import java.util.UUID;

/**
 * Summary representation of a VOICE centre.
 */
public record CentreSummaryResponse(
        UUID id,
        String name
) {
}

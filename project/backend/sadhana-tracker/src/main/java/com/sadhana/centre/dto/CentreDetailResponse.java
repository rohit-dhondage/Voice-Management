package com.sadhana.centre.dto;

import java.util.UUID;

/**
 * Detailed representation of a VOICE centre.
 */
public record CentreDetailResponse(
        UUID id,
        String name,
        String city,
        boolean active
) {
}

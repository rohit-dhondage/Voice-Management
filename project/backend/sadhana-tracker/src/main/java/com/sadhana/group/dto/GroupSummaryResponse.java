package com.sadhana.group.dto;

import java.util.UUID;

/**
 * Summary representation of a Sadhana group.
 */
public record GroupSummaryResponse(
        UUID id,
        String name
) {
}

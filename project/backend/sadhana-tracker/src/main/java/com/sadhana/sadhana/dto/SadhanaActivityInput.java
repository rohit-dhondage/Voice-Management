package com.sadhana.sadhana.dto;

import jakarta.validation.constraints.NotNull;

import java.util.UUID;

/**
 * Raw activity value submitted by the client. Clients never submit scores.
 */
public record SadhanaActivityInput(
        @NotNull(message = "Activity ID is required")
        UUID activityId,

        @NotNull(message = "Activity value is required")
        Object value
) {
}

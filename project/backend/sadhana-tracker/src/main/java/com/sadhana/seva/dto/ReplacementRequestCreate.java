package com.sadhana.seva.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * Request to transfer a Seva assignment to another eligible devotee.
 */
public record ReplacementRequestCreate(
        @NotNull(message = "targetUserId is required")
        UUID targetUserId,

        @Size(max = 500)
        String reason
) {
}

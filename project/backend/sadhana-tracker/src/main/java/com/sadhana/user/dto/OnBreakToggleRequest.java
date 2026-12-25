package com.sadhana.user.dto;

import jakarta.validation.constraints.NotNull;

/**
 * Self-service toggle for Seva On Break status.
 */
public record OnBreakToggleRequest(
        @NotNull(message = "onBreak is required")
        Boolean onBreak
) {
}

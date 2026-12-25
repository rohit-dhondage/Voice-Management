package com.sadhana.seva.dto;

import jakarta.validation.constraints.NotNull;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Direct FCFS Seva booking request.
 */
public record SevaBookingRequest(
        @NotNull(message = "sevaId is required")
        UUID sevaId,

        @NotNull(message = "sevaDate is required")
        LocalDate sevaDate
) {
}

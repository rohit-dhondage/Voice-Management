package com.sadhana.im.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public record ImAppointmentCreateRequest(
        @NotNull(message = "Centre ID is required")
        UUID centreId,

        @NotNull(message = "Devotee ID is required")
        UUID devoteeId,

        @Size(max = 500)
        String notes
) {
}

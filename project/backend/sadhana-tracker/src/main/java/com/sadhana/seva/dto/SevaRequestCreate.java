package com.sadhana.seva.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.UUID;

public record SevaRequestCreate(
        @NotNull(message = "Seva ID is required")
        UUID sevaId,

        @NotNull(message = "Slot ID is required")
        UUID slotId,

        @NotNull(message = "Requested date is required")
        LocalDate requestedDate,

        @Size(max = 500)
        String remarks
) {
}

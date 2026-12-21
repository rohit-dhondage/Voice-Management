package com.sadhana.seva.dto;

import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.UUID;

public record SevaRequestUpdate(
        UUID sevaId,
        UUID slotId,
        LocalDate requestedDate,
        @Size(max = 500)
        String remarks
) {
}

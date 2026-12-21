package com.sadhana.seva.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.UUID;

public record SevaAssignmentChangeCreateRequest(
        UUID requestedSlotId,
        LocalDate requestedDate,

        @NotBlank(message = "Reason is required")
        @Size(min = 3, max = 500)
        String reason
) {
}

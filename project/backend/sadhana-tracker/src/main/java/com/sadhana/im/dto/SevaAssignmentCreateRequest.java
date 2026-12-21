package com.sadhana.im.dto;

import jakarta.validation.constraints.NotNull;

import java.time.LocalDate;
import java.util.UUID;

public record SevaAssignmentCreateRequest(
        @NotNull(message = "Devotee ID is required")
        UUID devoteeId,

        @NotNull(message = "Seva ID is required")
        UUID sevaId,

        @NotNull(message = "Slot ID is required")
        UUID slotId,

        @NotNull(message = "Assignment date is required")
        LocalDate assignmentDate,

        UUID requestId
) {
}

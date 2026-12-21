package com.sadhana.counsellor.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public record CounsellorChangeCreateRequest(
        @NotNull(message = "Requested counsellor ID is required")
        UUID requestedCounsellorId,

        @Size(max = 500, message = "Reason must not exceed 500 characters")
        String reason
) {
}

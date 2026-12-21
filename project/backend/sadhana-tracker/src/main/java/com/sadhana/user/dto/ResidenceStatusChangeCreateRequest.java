package com.sadhana.user.dto;

import com.sadhana.user.entity.ResidenceStatus;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ResidenceStatusChangeCreateRequest(
        @NotNull(message = "Requested residence status is required")
        ResidenceStatus requestedStatus,

        @Size(max = 500, message = "Reason must not exceed 500 characters")
        String reason
) {
}

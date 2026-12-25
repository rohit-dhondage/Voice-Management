package com.sadhana.preacher.dto;

import com.sadhana.user.entity.ResidenceStatus;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Direct residence status update by an authorised preacher.
 */
public record ResidenceStatusUpdateRequest(
        @NotNull(message = "residenceStatus is required")
        ResidenceStatus residenceStatus,

        @Size(max = 500)
        String reason
) {
}

package com.sadhana.admin.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record AdminAppConfigUpdateRequest(
        @NotBlank String minimumAppVersion,
        @NotNull Boolean maintenanceMode,
        String maintenanceMessage
) {
}

package com.sadhana.im.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

/**
 * Request to create a one-off custom Seva for a specific date.
 */
public record CustomSevaCreateRequest(
        @NotBlank(message = "name is required")
        @Size(max = 120)
        String name,

        @Size(max = 500)
        String description,

        @NotNull(message = "sevaDate is required")
        LocalDate sevaDate,

        @NotNull(message = "capacityPerDay is required")
        @Min(value = 1, message = "capacityPerDay must be at least 1")
        Integer capacityPerDay
) {
}

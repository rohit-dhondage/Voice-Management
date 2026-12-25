package com.sadhana.im.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

/**
 * Request to update daily capacity of a Seva catalogue item for future dates.
 */
public record SevaCatalogueCapacityRequest(
        @NotNull(message = "capacityPerDay is required")
        @Min(value = 1, message = "capacityPerDay must be at least 1")
        Integer capacityPerDay
) {
}

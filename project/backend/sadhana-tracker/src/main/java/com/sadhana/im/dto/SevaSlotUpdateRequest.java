package com.sadhana.im.dto;

import jakarta.validation.constraints.Min;

public record SevaSlotUpdateRequest(
        @Min(value = 0, message = "Capacity must be >= 0")
        Integer capacity,

        Boolean active
) {
}

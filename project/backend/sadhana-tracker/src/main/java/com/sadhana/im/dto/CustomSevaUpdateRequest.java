package com.sadhana.im.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.util.List;

/**
 * Request body for editing or closing a custom Seva (PATCH /api/v1/im/seva/custom/{id}).
 */
public record CustomSevaUpdateRequest(
        @Size(min = 2, max = 120) String name,
        List<LocalDate> dates,
        @Min(1) Integer capacity,
        Boolean active
) {
}

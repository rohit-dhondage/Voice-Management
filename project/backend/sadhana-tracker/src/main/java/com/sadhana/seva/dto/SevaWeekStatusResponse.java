package com.sadhana.seva.dto;

import java.time.Instant;
import java.time.LocalDate;

/**
 * Seva week booking window status (opens Saturday 00:00:00 IST before the Monday).
 */
public record SevaWeekStatusResponse(
        LocalDate weekStartDate,
        LocalDate weekEndDate,
        boolean open,
        Instant opensAtUtc
) {
}

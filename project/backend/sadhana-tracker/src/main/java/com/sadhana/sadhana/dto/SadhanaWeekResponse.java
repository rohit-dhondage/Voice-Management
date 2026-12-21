package com.sadhana.sadhana.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

public record SadhanaWeekResponse(
        LocalDate weekStartDate,
        LocalDate weekEndDate,
        boolean locked,
        Instant lockedAt,
        double weeklyTotalScore,
        List<SadhanaEntryResponse> entries
) {
}

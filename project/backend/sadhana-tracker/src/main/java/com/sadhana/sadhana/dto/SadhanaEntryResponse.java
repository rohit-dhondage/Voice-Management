package com.sadhana.sadhana.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record SadhanaEntryResponse(
        UUID id,
        UUID userId,
        LocalDate entryDate,
        List<SadhanaActivityValueResponse> activities,
        double calculatedScore,
        boolean locked,
        Instant lockedAt,
        String remarks,
        Instant createdAt,
        Instant updatedAt
) {
}

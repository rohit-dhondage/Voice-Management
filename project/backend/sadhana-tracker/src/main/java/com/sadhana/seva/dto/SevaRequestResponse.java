package com.sadhana.seva.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public record SevaRequestResponse(
        UUID id,
        UUID devoteeId,
        String devoteeName,
        UUID sevaId,
        String sevaName,
        UUID slotId,
        String slotName,
        LocalDate requestedDate,
        String status,
        String remarks,
        Instant createdAt
) {
}

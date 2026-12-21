package com.sadhana.seva.dto;

import java.time.LocalDate;
import java.util.UUID;

public record SevaAssignmentResponse(
        UUID id,
        UUID devoteeId,
        String devoteeName,
        UUID sevaId,
        String sevaName,
        LocalDate assignmentDate,
        SevaSlotResponse slot,
        String status
) {
}

package com.sadhana.im.dto;

import com.sadhana.seva.entity.SevaAssignmentStatus;

import java.time.LocalDate;
import java.util.UUID;

public record SevaAssignmentUpdateRequest(
        UUID devoteeId,
        UUID slotId,
        LocalDate assignmentDate,
        SevaAssignmentStatus status
) {
}

package com.sadhana.seva.dto;

import java.util.UUID;

public record SevaSlotResponse(
        UUID id,
        String name,
        String startTime,
        String endTime,
        Integer capacity,
        Integer assignedCount,
        boolean active
) {
}

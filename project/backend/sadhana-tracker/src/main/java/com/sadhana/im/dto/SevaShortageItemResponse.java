package com.sadhana.im.dto;

import com.sadhana.seva.dto.SevaSlotResponse;

import java.time.LocalDate;
import java.util.UUID;

public record SevaShortageItemResponse(
        UUID sevaId,
        String sevaName,
        SevaSlotResponse slot,
        LocalDate date,
        int requiredCount,
        int assignedCount,
        int shortageCount
) {
}

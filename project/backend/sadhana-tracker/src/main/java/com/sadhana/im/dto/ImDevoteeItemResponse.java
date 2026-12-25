package com.sadhana.im.dto;

import java.util.UUID;

/**
 * Devotee summary item for IM Seva roster and On Break management.
 */
public record ImDevoteeItemResponse(
        UUID id,
        String uniqueId,
        String fullName,
        String groupName,
        boolean onBreak,
        boolean activeIm
) {
}

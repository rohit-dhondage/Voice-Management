package com.sadhana.preacher.dto;

import java.util.UUID;

/**
 * Summary representation of a devotee for preacher monitoring lists.
 */
public record DevoteeSummaryResponse(
        UUID id,
        String uniqueId,
        String fullName,
        String centreName,
        String groupName,
        String residenceStatus
) {
}

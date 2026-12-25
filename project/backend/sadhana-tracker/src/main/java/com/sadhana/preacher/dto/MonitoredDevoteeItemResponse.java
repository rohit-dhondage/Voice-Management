package com.sadhana.preacher.dto;

import java.util.UUID;

/**
 * Deduplicated monitored devotee item for preachers (with relationship scope).
 */
public record MonitoredDevoteeItemResponse(
        UUID id,
        String uniqueId,
        String fullName,
        String centreName,
        String groupName,
        String residenceStatus,
        String accountStatus,
        String relationship
) {
}

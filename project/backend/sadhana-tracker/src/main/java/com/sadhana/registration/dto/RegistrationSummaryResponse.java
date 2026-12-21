package com.sadhana.registration.dto;

import java.time.Instant;
import java.util.UUID;

/**
 * Registration summary for preacher pending approval queues.
 */
public record RegistrationSummaryResponse(
        UUID id,
        String fullName,
        String email,
        UUID centreId,
        String centreName,
        UUID groupId,
        String residenceStatus,
        String status,
        Instant submittedAt
) {
}

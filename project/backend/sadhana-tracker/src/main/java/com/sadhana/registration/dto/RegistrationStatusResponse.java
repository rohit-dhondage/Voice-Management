package com.sadhana.registration.dto;

import java.time.Instant;
import java.util.UUID;

/**
 * Registration status response matching openapi.yaml RegistrationStatusData.
 */
public record RegistrationStatusResponse(
        UUID id,
        String status,
        String applicantType,
        String reviewedByType,
        String rejectionReason,
        Instant submittedAt,
        Instant reviewedAt
) {
    public RegistrationStatusResponse(
            UUID id, String status, String rejectionReason, Instant submittedAt, Instant reviewedAt) {
        this(id, status, "DEVOTEE", null, rejectionReason, submittedAt, reviewedAt);
    }
}

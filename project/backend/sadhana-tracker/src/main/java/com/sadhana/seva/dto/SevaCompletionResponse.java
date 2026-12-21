package com.sadhana.seva.dto;

import java.time.Instant;
import java.util.UUID;

public record SevaCompletionResponse(
        UUID id,
        UUID assignmentId,
        boolean completed,
        Instant reportedAt,
        String verificationStatus,
        String remarks,
        String rejectionReason
) {
}

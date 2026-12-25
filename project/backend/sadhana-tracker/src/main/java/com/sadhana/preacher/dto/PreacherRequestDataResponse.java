package com.sadhana.preacher.dto;

import java.time.Instant;
import java.util.UUID;

/**
 * Unified pending workflow request item for preacher review (Counsellor Change, Residence Status, Centre Transfer).
 */
public record PreacherRequestDataResponse(
        UUID id,
        String requestType,
        UUID requesterId,
        String requesterName,
        String status,
        Instant createdAt
) {
}

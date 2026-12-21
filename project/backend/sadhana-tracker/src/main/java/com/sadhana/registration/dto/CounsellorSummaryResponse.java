package com.sadhana.registration.dto;

import java.util.UUID;

/**
 * Summary of an active registered preacher available as a counsellor.
 */
public record CounsellorSummaryResponse(
        UUID id,
        String name,
        UUID centreId,
        String centreName
) {
}

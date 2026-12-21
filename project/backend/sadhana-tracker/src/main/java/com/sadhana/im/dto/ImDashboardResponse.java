package com.sadhana.im.dto;

import java.util.UUID;

public record ImDashboardResponse(
        UUID centreId,
        long pendingRequestsCount,
        long pendingCompletionsCount,
        long pendingChangeRequestsCount,
        long activeShortagesCount
) {
}

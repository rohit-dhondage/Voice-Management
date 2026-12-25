package com.sadhana.admin.dto;

import java.util.Map;

public record AdminDashboardResponse(
        long totalPendingRequests,
        Map<String, Long> pendingByType,
        long centresWithoutHeadPreacher,
        long centresWithoutActiveIm
) {
}

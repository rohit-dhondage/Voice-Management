package com.sadhana.preacher.dto;

/**
 * Preacher dashboard summary counts.
 */
public record PreacherDashboardResponse(
        long counseleeCount,
        long centreResidentCount,
        long pendingRegistrationsCount,
        long pendingRequestsCount
) {
}

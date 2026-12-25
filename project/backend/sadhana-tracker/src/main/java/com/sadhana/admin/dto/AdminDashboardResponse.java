package com.sadhana.admin.dto;

import java.time.Instant;
import java.util.List;
import java.util.Map;

public record AdminDashboardResponse(
        long totalPendingRequests,
        Map<String, Long> pendingByType,
        AgeBucketCounts pendingByAgeBucket,
        long centresWithoutHeadPreacher,
        long centresWithoutActiveIm,
        List<ScheduledJobStatus> lastScheduledJobResults
) {
    public record AgeBucketCounts(long under3Days, long threeToSevenDays, long sevenPlusDays) {
    }

    public record ScheduledJobStatus(String jobName, String status, Instant lastRunAt, String message) {
    }
}

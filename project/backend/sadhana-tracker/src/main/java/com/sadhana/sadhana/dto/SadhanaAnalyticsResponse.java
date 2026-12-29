package com.sadhana.sadhana.dto;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Server-calculated analytical dashboard response shared identically between
 * devotee self-view and preacher/counsellor read-only monitoring view.
 */
public record SadhanaAnalyticsResponse(
        String period,
        UUID devoteeId,
        String devoteeName,
        String uniqueId,
        String groupName,
        String configVersion,
        String mostConsistentWeekday,
        double bodyPercent,
        double soulPercent,
        double studiesPercent,
        KpiData kpis,
        List<WheelSlice> wheelSlices,
        List<WeeklyPoint> weeklyPoints,
        List<MonthlyPoint> monthlyPoints,
        List<DailyPoint> dailyPoints,
        List<ActivityRow> activities,
        List<RankHistoryPoint> rankHistory,
        List<Insight> insights
) {
    public record KpiData(
            double overallSadhanaPercent,
            double consistencyPercent,
            int currentStreakDays,
            int longestStreakDays,
            double weeklyAveragePercent,
            double monthlyAveragePercent,
            String bestCategoryLabel,
            double bestCategoryPercent,
            double improvementDeltaPercent,
            int completedLockedWeeks,
            int onTimeSubmissions,
            int lateSubmissions,
            int missedDays
    ) {}

    public record WheelSlice(
            String id,
            String title,
            String shortLabel,
            String pillar,
            double scorePercent,
            double deltaPercent,
            String summaryMetric,
            List<String> activityCodes,
            int completedCount,
            int totalCount
    ) {}

    public record WeeklyPoint(
            LocalDate weekStartDate,
            String label,
            boolean locked,
            double finalPercent,
            double bodyPercent,
            double soulPercent,
            double studiesPercent
    ) {}

    public record MonthlyPoint(
            String monthLabel,
            double overallPercent,
            double bodyPercent,
            double soulPercent,
            double studiesPercent,
            double consistencyPercent,
            int eligibleLockedWeeks
    ) {}

    public record DayActivityInsight(
            String activityCode,
            String activityName,
            String pillar,
            String rawValueLabel,
            double marksEarned,
            double maxMarks,
            String note
    ) {}

    public record DailyPoint(
            LocalDate date,
            double scorePercent,
            String submissionState,
            boolean locked,
            double bodyPercent,
            double soulPercent,
            double studiesPercent,
            double cardFillingMarks,
            String submittedAtLabelIst,
            String comparisonNote,
            List<DayActivityInsight> activities
    ) {}

    public record DistributionBucket(
            String label,
            int count,
            boolean isTarget
    ) {}

    public record ActivityRow(
            String code,
            String name,
            String sliceId,
            String pillar,
            double achievementPercent,
            double consistencyPercent,
            double deltaPercent,
            String actualLabel,
            String targetLabel,
            Double targetProgress,
            String distributionTitle,
            List<DistributionBucket> distribution
    ) {}

    public record RankHistoryPoint(
            String periodLabel,
            int rank,
            int totalParticipants
    ) {}

    public record Insight(
            String kind,
            String title,
            String description,
            String relatedSliceId
    ) {}
}

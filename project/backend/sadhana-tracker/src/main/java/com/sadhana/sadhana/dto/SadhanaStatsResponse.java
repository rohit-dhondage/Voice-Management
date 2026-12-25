package com.sadhana.sadhana.dto;

import java.time.LocalDate;

/**
 * Devotee Sadhana streak and monthly consistency statistics.
 */
public record SadhanaStatsResponse(
        int currentStreakDays,
        int bestStreakDays,
        int totalDaysFilled,
        int daysFilledInMonth,
        int eligibleDaysInMonth,
        double monthlyConsistencyPercent,
        Integer previousMonthDaysFilled,
        LocalDate asOfIstDate
) {
}

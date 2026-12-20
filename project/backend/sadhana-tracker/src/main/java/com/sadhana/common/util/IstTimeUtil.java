package com.sadhana.common.util;

import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.temporal.TemporalAdjusters;

/**
 * Authoritative IST (Asia/Kolkata) time utility for Sadhana weekly cycles,
 * Monday 11:59 PM IST permanent score locking, and Seva time windows.
 */
public final class IstTimeUtil {

    public static final ZoneId IST_ZONE = ZoneId.of("Asia/Kolkata");
    private static final LocalTime LOCK_TIME = LocalTime.of(23, 59, 59);

    private IstTimeUtil() {
    }

    public static LocalDate todayIst() {
        return LocalDate.now(IST_ZONE);
    }

    public static Instant nowUtc() {
        return Instant.now();
    }

    /**
     * Returns the Monday start date of the Sadhana week (Monday–Sunday) containing {@code date}.
     */
    public static LocalDate weekStartMonday(LocalDate date) {
        return date.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
    }

    /**
     * Returns the Sunday end date of the Sadhana week starting on {@code weekStartDate}.
     */
    public static LocalDate weekEndSunday(LocalDate weekStartDate) {
        return weekStartDate.plusDays(6);
    }

    /**
     * Returns the permanent lock instant for a Sadhana week:
     * Monday following the week's Sunday at 23:59:59 IST.
     */
    public static Instant weeklyLockDeadlineUtc(LocalDate weekStartMonday) {
        LocalDate followingMonday = weekStartMonday.plusWeeks(1);
        return ZonedDateTime.of(followingMonday, LOCK_TIME, IST_ZONE).toInstant();
    }

    /**
     * Returns true if the Sadhana week containing {@code entryDate} is permanently locked at {@code now}.
     */
    public static boolean isWeekLocked(LocalDate entryDate, Instant now) {
        LocalDate weekStart = weekStartMonday(entryDate);
        return now.isAfter(weeklyLockDeadlineUtc(weekStart));
    }

    /**
     * Checks daily card-filling mark eligibility:
     * 5 marks if submitted on {@code entryDate} or the following day before 23:59:59 IST; 0 otherwise.
     */
    public static boolean isEligibleForCardFillingMarks(LocalDate entryDate, Instant submittedAt) {
        LocalDate submittedIstDate = submittedAt.atZone(IST_ZONE).toLocalDate();
        return !submittedIstDate.isBefore(entryDate) && !submittedIstDate.isAfter(entryDate.plusDays(1));
    }
}

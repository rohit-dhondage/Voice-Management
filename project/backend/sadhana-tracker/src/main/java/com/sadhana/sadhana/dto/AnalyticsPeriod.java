package com.sadhana.sadhana.dto;

/**
 * Time window selector for the Sadhana Analytical Dashboard.
 */
public enum AnalyticsPeriod {
    ONE_WEEK(1, "Last 1 week"),
    ONE_MONTH(4, "Last 1 month"),
    THREE_MONTHS(12, "Last 3 months"),
    FOUR_WEEKS(4, "Last 4 weeks"),
    EIGHT_WEEKS(8, "Last 8 weeks"),
    TWELVE_WEEKS(12, "Last 12 weeks"),
    SIX_MONTHS(26, "Last 6 months");

    private final int weekCount;
    private final String label;

    AnalyticsPeriod(int weekCount, String label) {
        this.weekCount = weekCount;
        this.label = label;
    }

    public int weekCount() {
        return weekCount;
    }

    public String label() {
        return label;
    }
}

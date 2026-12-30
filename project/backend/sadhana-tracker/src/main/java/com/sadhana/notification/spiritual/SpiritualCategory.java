package com.sadhana.notification.spiritual;

/**
 * The 7 primary emotional encouragement categories.
 * Activity patterns are treated strictly as candidate indicators, never diagnoses.
 */
public enum SpiritualCategory {
    GUILT(4, "Fresh Start", "BG 9.31", "/sadhana/log", "Begin Today's Sadhana"),
    LAZINESS(5, "Begin Small", "NOI 3", "/sadhana/log", "Start One Activity"),
    DISCOURAGEMENT(3, "Patience", "BG 2.40", "/sadhana/analytics", "View Your Progress"),
    DISCONNECTION(2, "Reconnect", "BG 9.34", "/sadhana/log", "Open Sadhana Card"),
    PRIDE(6, "Humility", "BG 13.8-12", "/sadhana/report", "Review Weekly Summary"),
    MISSING_DAYS(1, "Welcome Back", "BG 6.40", "/sadhana/log", "Resume Today's Sadhana"),
    OVERWHELMED(4, "One Step", "BG 12.9", "/sadhana/log", "See Today's List");

    private final int priority;
    private final String shortLabel;
    private final String primaryReference;
    private final String defaultActionRoute;
    private final String defaultActionLabel;

    SpiritualCategory(
            int priority,
            String shortLabel,
            String primaryReference,
            String defaultActionRoute,
            String defaultActionLabel
    ) {
        this.priority = priority;
        this.shortLabel = shortLabel;
        this.primaryReference = primaryReference;
        this.defaultActionRoute = defaultActionRoute;
        this.defaultActionLabel = defaultActionLabel;
    }

    public int priority() {
        return priority;
    }

    public String shortLabel() {
        return shortLabel;
    }

    public String primaryReference() {
        return primaryReference;
    }

    public String defaultActionRoute() {
        return defaultActionRoute;
    }

    public String defaultActionLabel() {
        return defaultActionLabel;
    }
}

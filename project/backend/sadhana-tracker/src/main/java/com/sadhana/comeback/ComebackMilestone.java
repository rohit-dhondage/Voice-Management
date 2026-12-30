package com.sadhana.comeback;

public enum ComebackMilestone {
    FIRST_RETURN("First Return", 1),
    FINDING_RHYTHM("Finding Rhythm", 2),
    RENEWED_DETERMINATION("Renewed Determination", 3),
    WEEK_OF_DEVOTION("A Week of Devotion", 7);

    private final String label;
    private final int consecutiveDaysRequired;

    ComebackMilestone(String label, int consecutiveDaysRequired) {
        this.label = label;
        this.consecutiveDaysRequired = consecutiveDaysRequired;
    }

    public String label() {
        return label;
    }

    public int consecutiveDaysRequired() {
        return consecutiveDaysRequired;
    }
}

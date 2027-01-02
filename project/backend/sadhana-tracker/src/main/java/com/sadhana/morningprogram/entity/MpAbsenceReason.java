package com.sadhana.morningprogram.entity;

public enum MpAbsenceReason {
    HEALTH_ISSUE("Health issue"),
    GONE_TO_TEMPLE("Gone to temple"),
    GONE_FOR_WORK("Gone to work"),
    EXAM_STUDY("Exam study"),
    OTHER("Other");

    private final String label;

    MpAbsenceReason(String label) {
        this.label = label;
    }

    public String getLabel() {
        return label;
    }
}

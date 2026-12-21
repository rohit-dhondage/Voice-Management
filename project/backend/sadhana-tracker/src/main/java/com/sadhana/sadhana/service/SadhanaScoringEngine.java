package com.sadhana.sadhana.service;

import com.sadhana.sadhana.entity.SadhanaActivity;

/**
 * Abstraction for backend Sadhana activity validation and scoring.
 */
public interface SadhanaScoringEngine {

    /**
     * Validates {@code rawValue} against {@code activity} rules and returns normalised string representation.
     */
    String validateAndNormalize(SadhanaActivity activity, Object rawValue);

    /**
     * Calculates authoritative marks for a single activity under the given Sadhana group.
     */
    double calculateActivityMarks(String groupCode, SadhanaActivity activity, String normalizedValue);
}

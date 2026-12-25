package com.sadhana.sadhana.dto;

/**
 * Checkpoint slab definition for a Sadhana activity.
 */
public record SadhanaSlabResponse(
        String label,
        String upToAndIncluding,
        double marks
) {
}

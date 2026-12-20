package com.sadhana.common.exception;

/**
 * Field-level validation error included in RFC 9457 Problem Details responses.
 */
public record FieldErrorItem(
        String field,
        String message
) {
}

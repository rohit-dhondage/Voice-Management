package com.sadhana.preacher.dto;

import jakarta.validation.constraints.Size;

/**
 * Optional reason when suspending or reactivating a devotee account.
 */
public record SuspendDevoteeRequest(
        @Size(max = 500)
        String reason
) {
}

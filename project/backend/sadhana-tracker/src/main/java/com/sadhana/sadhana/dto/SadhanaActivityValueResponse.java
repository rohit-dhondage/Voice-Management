package com.sadhana.sadhana.dto;

import java.util.UUID;

public record SadhanaActivityValueResponse(
        UUID activityId,
        String activityName,
        Object value
) {
}

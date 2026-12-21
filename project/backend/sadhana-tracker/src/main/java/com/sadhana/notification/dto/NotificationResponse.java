package com.sadhana.notification.dto;

import java.time.Instant;
import java.util.UUID;

public record NotificationResponse(
        UUID id,
        String title,
        String body,
        String type,
        boolean read,
        boolean mandatory,
        Instant createdAt
) {
}

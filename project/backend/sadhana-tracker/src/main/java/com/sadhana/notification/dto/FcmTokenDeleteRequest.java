package com.sadhana.notification.dto;

import jakarta.validation.constraints.NotBlank;

public record FcmTokenDeleteRequest(
        @NotBlank(message = "FCM token is required")
        String token
) {
}

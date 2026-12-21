package com.sadhana.notification.dto;

import com.sadhana.notification.entity.DevicePlatform;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record FcmTokenRequest(
        @NotBlank(message = "FCM token is required")
        String token,

        @NotNull(message = "Platform is required")
        DevicePlatform platform
) {
}

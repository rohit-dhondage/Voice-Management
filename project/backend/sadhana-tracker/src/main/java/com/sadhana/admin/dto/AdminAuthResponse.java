package com.sadhana.admin.dto;

import java.time.Instant;

public record AdminAuthResponse(
        String accessToken,
        String refreshToken,
        String tokenType,
        Instant expiresAt
) {
}

package com.sadhana.auth.dto;

import java.time.Instant;

public record OtpVerifyResponse(
        String verificationToken,
        Instant expiresAt
) {
}

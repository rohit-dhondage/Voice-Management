package com.sadhana.auth.dto;

import java.time.Instant;

public record OtpRequestResponse(
        Instant expiresAt,
        long resendAfterSeconds
) {
}

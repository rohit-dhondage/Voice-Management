package com.sadhana.config;

import jakarta.validation.constraints.Min;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.validation.annotation.Validated;

/**
 * Typed configuration properties for Mobile OTP policy.
 */
@Validated
@ConfigurationProperties(prefix = "app.auth.otp")
public record OtpProperties(
        @Min(1) long expiryMinutes,
        @Min(1) long resendCooldownSeconds,
        @Min(1) long verificationTokenExpiryMinutes,
        @Min(4) int length
) {
}

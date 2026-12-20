package com.sadhana.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/**
 * Request to verify OTP and complete mobile number change.
 */
public record MobileChangeVerifyRequest(
        @NotBlank(message = "New mobile number is required")
        @Pattern(regexp = "^\\+?[1-9]\\d{7,14}$", message = "Invalid mobile number format")
        String newMobileNumber,

        @NotBlank(message = "OTP is required")
        @Pattern(regexp = "^\\d{4,8}$", message = "OTP must be numeric")
        String otp
) {
}

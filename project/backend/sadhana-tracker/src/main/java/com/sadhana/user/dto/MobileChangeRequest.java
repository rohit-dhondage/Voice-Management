package com.sadhana.user.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/**
 * Request to initiate a mobile number change via OTP.
 */
public record MobileChangeRequest(
        @NotBlank(message = "New mobile number is required")
        @Pattern(regexp = "^\\+?[1-9]\\d{7,14}$", message = "Invalid mobile number format")
        String newMobileNumber
) {
}

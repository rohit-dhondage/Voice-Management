package com.sadhana.registration.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * Preacher self-registration request; requires existing authorised preacher approval.
 */
public record PreacherOnboardingRequest(
        @NotBlank(message = "Verification token is required")
        String verificationToken,

        @NotBlank(message = "Full name is required")
        @Size(min = 2, max = 120)
        String fullName,

        @Email(message = "Email must be valid")
        @Size(max = 160)
        String email,

        @NotNull(message = "Centre ID is required")
        UUID centreId
) {
}

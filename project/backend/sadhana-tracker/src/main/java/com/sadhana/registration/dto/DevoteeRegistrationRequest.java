package com.sadhana.registration.dto;

import com.sadhana.user.entity.ResidenceStatus;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * Devotee registration request matching openapi.yaml DevoteeRegistrationRequest.
 * Email and profilePhotoUrl are optional; Member ID and role are assigned by the backend.
 */
public record DevoteeRegistrationRequest(
        @NotBlank(message = "Verification token is required")
        String verificationToken,

        @NotBlank(message = "Full name is required")
        @Size(min = 2, max = 120, message = "Full name must be between 2 and 120 characters")
        String fullName,

        @Email(message = "Email must be valid")
        @Size(max = 160)
        String email,

        @NotNull(message = "Centre ID is required")
        UUID centreId,

        @NotNull(message = "Group ID is required")
        UUID groupId,

        @NotNull(message = "Counsellor ID is required")
        UUID counsellorId,

        @NotNull(message = "Residence status is required")
        ResidenceStatus residenceStatus,

        @Size(max = 500)
        String profilePhotoUrl
) {
}

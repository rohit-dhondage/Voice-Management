package com.sadhana.user.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Size;

/**
 * Editable profile fields only. Protected fields (role, IM status, account status,
 * centre, counsellor) cannot be modified through this DTO.
 */
public record UpdateUserProfileRequest(
        @Size(min = 2, max = 100, message = "Full name must be between 2 and 100 characters")
        String fullName,

        @Email(message = "Email must be valid")
        @Size(max = 160, message = "Email must not exceed 160 characters")
        String email,

        @Size(max = 500, message = "Profile photo URL must not exceed 500 characters")
        String profilePhotoUrl
) {
}

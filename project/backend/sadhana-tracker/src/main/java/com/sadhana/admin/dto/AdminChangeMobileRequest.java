package com.sadhana.admin.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record AdminChangeMobileRequest(
        @NotBlank @Pattern(regexp = "^\\+[1-9]\\d{7,14}$") String newMobileNumber,
        @NotBlank String verificationToken,
        @NotBlank @Size(min = 5, max = 500) String reason
) {
}

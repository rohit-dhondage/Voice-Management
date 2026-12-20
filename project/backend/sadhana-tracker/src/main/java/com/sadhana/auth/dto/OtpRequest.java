package com.sadhana.auth.dto;

import com.sadhana.auth.entity.OtpPurpose;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

public record OtpRequest(
        @NotBlank(message = "Mobile number is required")
        @Pattern(regexp = "^\\+?[1-9]\\d{7,14}$", message = "Invalid mobile number format")
        String mobileNumber,

        @NotNull(message = "OTP purpose is required")
        OtpPurpose purpose
) {
}

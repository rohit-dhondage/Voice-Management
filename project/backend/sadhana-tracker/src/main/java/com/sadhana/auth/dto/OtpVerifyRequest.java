package com.sadhana.auth.dto;

import com.sadhana.auth.entity.OtpPurpose;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

public record OtpVerifyRequest(
        @NotBlank(message = "Mobile number is required")
        @Pattern(regexp = "^\\+?[1-9]\\d{7,14}$", message = "Invalid mobile number format")
        String mobileNumber,

        @NotBlank(message = "OTP is required")
        @Pattern(regexp = "^\\d{4,8}$", message = "OTP must be numeric")
        String otp,

        @NotNull(message = "OTP purpose is required")
        OtpPurpose purpose
) {
}

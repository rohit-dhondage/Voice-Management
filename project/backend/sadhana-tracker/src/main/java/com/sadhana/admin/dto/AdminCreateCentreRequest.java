package com.sadhana.admin.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record AdminCreateCentreRequest(
        @NotBlank @Size(min = 2, max = 10) String code,
        @NotBlank @Size(max = 120) String name,
        @NotBlank @Size(max = 80) String city
) {
}

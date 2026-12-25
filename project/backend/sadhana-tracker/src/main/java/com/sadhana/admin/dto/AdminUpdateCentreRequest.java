package com.sadhana.admin.dto;

import jakarta.validation.constraints.Size;

public record AdminUpdateCentreRequest(
        @Size(max = 120) String name,
        @Size(max = 80) String city,
        Boolean active
) {
}

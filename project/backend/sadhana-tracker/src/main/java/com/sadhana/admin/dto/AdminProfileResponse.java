package com.sadhana.admin.dto;

import java.util.UUID;

public record AdminProfileResponse(
        UUID id,
        String email,
        String fullName,
        boolean active
) {
}

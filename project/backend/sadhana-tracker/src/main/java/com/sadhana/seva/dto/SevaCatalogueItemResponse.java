package com.sadhana.seva.dto;

import java.util.UUID;

public record SevaCatalogueItemResponse(
        UUID id,
        String name,
        String description,
        boolean active
) {
}

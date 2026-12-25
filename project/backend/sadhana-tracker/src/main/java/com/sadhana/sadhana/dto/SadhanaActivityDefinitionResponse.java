package com.sadhana.sadhana.dto;

import java.util.List;
import java.util.UUID;

public record SadhanaActivityDefinitionResponse(
        UUID id,
        String code,
        String name,
        String category,
        String valueType,
        String unit,
        List<String> allowedValues,
        Double minValue,
        Double maxValue,
        double weeklyMaxMarks,
        Double weeklyTarget,
        Object notDoneValue,
        List<SadhanaSlabResponse> slabs,
        String configVersion
) {
}

package com.sadhana.sadhana.dto;

import com.sadhana.sadhana.entity.ActivityValueType;
import com.sadhana.sadhana.entity.SadhanaActivity;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.entity.SadhanaEntryActivity;
import com.sadhana.sadhana.entity.SadhanaEntryAudit;
import com.sadhana.sadhana.service.SadhanaScoringSpec;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import org.springframework.stereotype.Component;

import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Maps Sadhana entities to API response DTOs.
 */
@Component
public class SadhanaMapper {

    public SadhanaActivityDefinitionResponse toDefinitionResponse(
            SadhanaActivity act, String groupCode, SadhanaScoringSpec spec) {
        List<String> allowed = act.getAllowedValues() == null || act.getAllowedValues().isBlank()
                ? null
                : Arrays.asList(act.getAllowedValues().split(","));
        return new SadhanaActivityDefinitionResponse(
                act.getId(),
                act.getCode(),
                act.getName(),
                act.getCategory().name(),
                act.getValueType().name(),
                act.getUnit().name(),
                allowed,
                act.getMinValue(),
                act.getMaxValue(),
                spec.weeklyMaxMarks(act.getCode()),
                spec.weeklyTarget(act.getCode(), groupCode),
                spec.notDoneValue(act),
                spec.slabs(act.getCode(), groupCode),
                SadhanaScoringSpec.CONFIG_VERSION
        );
    }

    public SadhanaEntryResponse toEntryResponse(
            SadhanaEntry entry,
            Map<UUID, ActivityValueType> typeByActivityId
    ) {
        List<SadhanaActivityValueResponse> activityValues = entry.getActivities().stream()
                .map(a -> new SadhanaActivityValueResponse(
                        a.getActivityId(),
                        a.getActivityName(),
                        deserializeValue(a, typeByActivityId.get(a.getActivityId()))))
                .toList();

        return new SadhanaEntryResponse(
                entry.getId(),
                entry.getUserId(),
                entry.getEntryDate(),
                activityValues,
                roundTwoDecimals(entry.getCalculatedScore()),
                entry.isLocked(),
                entry.getLockedAt(),
                entry.getRemarks(),
                entry.getCreatedAt(),
                entry.getUpdatedAt()
        );
    }

    public AuditHistoryItemResponse toAuditResponse(SadhanaEntryAudit audit) {
        return new AuditHistoryItemResponse(
                audit.getId(),
                audit.getAction(),
                audit.getModifiedById(),
                audit.getModifiedByName(),
                audit.getOriginalEntry(),
                audit.getCorrectedEntry(),
                audit.getReason(),
                audit.getCreatedAt()
        );
    }

    public double roundTwoDecimals(double value) {
        return Math.round(value * 100.0) / 100.0;
    }

    private Object deserializeValue(SadhanaEntryActivity act, ActivityValueType type) {
        if (type == null) {
            return act.getRawValue();
        }
        return switch (type) {
            case BOOLEAN -> Boolean.parseBoolean(act.getRawValue());
            case INTEGER -> Integer.parseInt(act.getRawValue());
            case DECIMAL -> Double.parseDouble(act.getRawValue());
            case TIME, ENUM -> act.getRawValue();
        };
    }
}

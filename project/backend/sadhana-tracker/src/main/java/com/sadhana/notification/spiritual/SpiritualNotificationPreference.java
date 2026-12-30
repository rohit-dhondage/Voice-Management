package com.sadhana.notification.spiritual;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalTime;
import java.util.Arrays;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "spiritual_notification_preferences")
public class SpiritualNotificationPreference extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false, unique = true)
    private UUID userId;

    @Column(name = "enabled", nullable = false)
    private boolean enabled = true;

    @Column(name = "enabled_categories_csv", nullable = false, length = 256)
    private String enabledCategoriesCsv =
            "GUILT,LAZINESS,DISCOURAGEMENT,DISCONNECTION,PRIDE,MISSING_DAYS,OVERWHELMED";

    @Column(name = "daily_limit", nullable = false)
    private int dailyLimit = 1;

    @Column(name = "auto_adapt_from_activity", nullable = false)
    private boolean autoAdaptFromActivity = true;

    @Column(name = "quiet_hours_start", nullable = false)
    private LocalTime quietHoursStart = LocalTime.of(22, 0);

    @Column(name = "quiet_hours_end", nullable = false)
    private LocalTime quietHoursEnd = LocalTime.of(4, 30);

    @Column(name = "timezone", nullable = false, length = 64)
    private String timezone = "Asia/Kolkata";

    @Column(name = "language_code", nullable = false, length = 8)
    private String languageCode = "en";

    public Set<SpiritualCategory> enabledCategorySet() {
        if (enabledCategoriesCsv == null || enabledCategoriesCsv.isBlank()) {
            return Set.of();
        }
        return Arrays.stream(enabledCategoriesCsv.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .map(SpiritualCategory::valueOf)
                .collect(Collectors.toSet());
    }

    public boolean isWithinQuietHours(LocalTime localTime, LocalTime start, LocalTime end) {
        if (start.equals(end)) return false;
        if (start.isBefore(end)) {
            return !localTime.isBefore(start) && localTime.isBefore(end);
        }
        // Overnight quiet window (e.g. 22:00 -> 04:30)
        return !localTime.isBefore(start) || localTime.isBefore(end);
    }
}

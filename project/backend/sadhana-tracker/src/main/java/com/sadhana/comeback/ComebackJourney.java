package com.sadhana.comeback;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.LinkedHashSet;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "comeback_journeys")
public class ComebackJourney extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 32)
    private ComebackStatus status = ComebackStatus.ACTIVE;

    @Column(name = "started_at", nullable = false)
    private Instant startedAt;

    @Column(name = "last_activity_date")
    private LocalDate lastActivityDate;

    @Column(name = "completed_at")
    private Instant completedAt;

    @Column(name = "activity_days_count", nullable = false)
    private int activityDaysCount = 0;

    @Column(name = "consecutive_days_count", nullable = false)
    private int consecutiveDaysCount = 0;

    @Column(name = "completed_milestones_csv", nullable = false, length = 256)
    private String completedMilestonesCsv = "";

    @Column(name = "welcome_screen_shown", nullable = false)
    private boolean welcomeScreenShown = false;

    @Column(name = "sent_notifications_csv", nullable = false, length = 256)
    private String sentNotificationsCsv = "";

    @Column(name = "last_app_open_at")
    private Instant lastAppOpenAt;

    @Column(name = "last_sync_at")
    private Instant lastSyncAt;

    public Set<String> completedMilestonesSet() {
        if (completedMilestonesCsv == null || completedMilestonesCsv.isBlank()) {
            return new LinkedHashSet<>();
        }
        return Arrays.stream(completedMilestonesCsv.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .collect(Collectors.toCollection(LinkedHashSet::new));
    }

    public boolean addMilestone(ComebackMilestone milestone) {
        Set<String> set = completedMilestonesSet();
        boolean added = set.add(milestone.name());
        if (added) {
            this.completedMilestonesCsv = String.join(",", set);
        }
        return added;
    }

    public Set<String> sentNotificationsSet() {
        if (sentNotificationsCsv == null || sentNotificationsCsv.isBlank()) {
            return new LinkedHashSet<>();
        }
        return Arrays.stream(sentNotificationsCsv.split(","))
                .map(String::trim)
                .filter(s -> !s.isEmpty())
                .collect(Collectors.toCollection(LinkedHashSet::new));
    }

    public boolean markNotificationSent(String key) {
        Set<String> set = sentNotificationsSet();
        boolean added = set.add(key);
        if (added) {
            this.sentNotificationsCsv = String.join(",", set);
        }
        return added;
    }
}

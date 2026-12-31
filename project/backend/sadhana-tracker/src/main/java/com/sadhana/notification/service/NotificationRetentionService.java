package com.sadhana.notification.service;

import com.sadhana.notification.repository.NotificationRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.Set;

/**
 * Scheduled retention cleanup for in-app notifications:
 * - Ephemeral daily reminders/alerts expire after 48 hours.
 * - Decision/rejection records remain available for 30 days.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationRetentionService {

    public static final Set<String> EPHEMERAL_DAILY_TYPES = Set.of(
            "SADHANA_DEADLINE",
            "OFFERING_ALERT",
            "SEVA_REMINDER"
    );

    public static final Duration DAILY_RETENTION = Duration.ofHours(48);
    public static final Duration DECISION_RETENTION = Duration.ofDays(30);

    private final NotificationRepository notificationRepository;

    @Scheduled(cron = "0 0 3 * * *", zone = "Asia/Kolkata")
    @Transactional
    public void runNightlyCleanup() {
        int deleted = pruneExpired(Instant.now());
        if (deleted > 0) {
            log.info("Notification retention cleanup deleted {} expired rows", deleted);
        }
    }

    @Transactional
    public int pruneExpired(Instant now) {
        Instant dailyCutoff = now.minus(DAILY_RETENTION);
        Instant decisionCutoff = now.minus(DECISION_RETENTION);

        int dailyDeleted = notificationRepository.deleteByTypeInAndCreatedAtBefore(
                EPHEMERAL_DAILY_TYPES,
                dailyCutoff
        );
        int decisionsDeleted = notificationRepository.deleteByTypeNotInAndCreatedAtBefore(
                EPHEMERAL_DAILY_TYPES,
                decisionCutoff
        );
        return dailyDeleted + decisionsDeleted;
    }
}

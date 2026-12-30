package com.sadhana.notification.spiritual;

import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.util.List;

/**
 * Hourly scheduler evaluating candidate encouragement notifications.
 * Disabled by default until scriptural content is human-verified and FCM
 * credentials are configured on the server.
 */
@Slf4j
@Component
public class SpiritualNotificationScheduler {

    private final boolean enabled;
    private final UserRepository userRepository;
    private final SpiritualNotificationService service;

    public SpiritualNotificationScheduler(
            @Value("${app.spiritual-notifications.scheduler-enabled:false}") boolean enabled,
            UserRepository userRepository,
            SpiritualNotificationService service
    ) {
        this.enabled = enabled;
        this.userRepository = userRepository;
        this.service = service;
    }

    @Scheduled(cron = "0 0 * * * *")
    public void runHourlyDispatch() {
        if (!enabled) {
            return;
        }
        Instant now = Instant.now();
        List<User> activeUsers = userRepository.findAll().stream()
                .filter(u -> u.getAccountStatus() == AccountStatus.ACTIVE)
                .toList();
        int sent = 0;
        for (User u : activeUsers) {
            try {
                if (service.evaluateAndDispatchForUser(u.getId(), now).isPresent()) {
                    sent++;
                }
            } catch (Exception ex) {
                log.warn("Spiritual notification dispatch skipped for user={}: {}", u.getId(), ex.getMessage());
            }
        }
        log.info("Spiritual notification hourly run complete: evaluated={}, dispatched={}", activeUsers.size(), sent);
    }
}

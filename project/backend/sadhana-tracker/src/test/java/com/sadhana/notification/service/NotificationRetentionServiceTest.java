package com.sadhana.notification.service;

import com.sadhana.notification.repository.NotificationRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Instant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class NotificationRetentionServiceTest {

    @Mock
    private NotificationRepository notificationRepository;

    @InjectMocks
    private NotificationRetentionService service;

    @Test
    void pruneExpiredApplies48hToDailyAlertsAnd30dToDecisions() {
        Instant now = Instant.parse("2026-12-31T21:30:00Z");
        Instant expectedDailyCutoff = now.minus(NotificationRetentionService.DAILY_RETENTION);
        Instant expectedDecisionCutoff = now.minus(NotificationRetentionService.DECISION_RETENTION);

        when(notificationRepository.deleteByTypeInAndCreatedAtBefore(
                NotificationRetentionService.EPHEMERAL_DAILY_TYPES,
                expectedDailyCutoff
        )).thenReturn(5);
        when(notificationRepository.deleteByTypeNotInAndCreatedAtBefore(
                NotificationRetentionService.EPHEMERAL_DAILY_TYPES,
                expectedDecisionCutoff
        )).thenReturn(2);

        int deleted = service.pruneExpired(now);

        assertThat(deleted).isEqualTo(7);
        verify(notificationRepository).deleteByTypeInAndCreatedAtBefore(
                NotificationRetentionService.EPHEMERAL_DAILY_TYPES,
                expectedDailyCutoff
        );
        verify(notificationRepository).deleteByTypeNotInAndCreatedAtBefore(
                NotificationRetentionService.EPHEMERAL_DAILY_TYPES,
                expectedDecisionCutoff
        );
    }
}

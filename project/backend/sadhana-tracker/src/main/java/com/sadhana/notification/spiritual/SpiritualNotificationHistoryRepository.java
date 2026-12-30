package com.sadhana.notification.spiritual;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface SpiritualNotificationHistoryRepository
        extends JpaRepository<SpiritualNotificationHistory, UUID> {

    Page<SpiritualNotificationHistory> findByUserIdOrderBySentAtDesc(UUID userId, Pageable pageable);

    List<SpiritualNotificationHistory> findByUserIdOrderBySentAtDesc(UUID userId);

    long countByUserIdAndSentAtBetween(UUID userId, Instant from, Instant to);
}

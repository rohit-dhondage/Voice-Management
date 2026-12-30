package com.sadhana.notification.spiritual;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface SpiritualNotificationPreferenceRepository
        extends JpaRepository<SpiritualNotificationPreference, UUID> {

    Optional<SpiritualNotificationPreference> findByUserId(UUID userId);
}

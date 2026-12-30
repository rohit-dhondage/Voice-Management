package com.sadhana.notification.spiritual;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface SpiritualNotificationTemplateRepository
        extends JpaRepository<SpiritualNotificationTemplate, UUID> {

    List<SpiritualNotificationTemplate> findByActiveTrueAndApprovalStatusAndLanguageCode(
            String approvalStatus, String languageCode);
}

package com.sadhana.notification.spiritual;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "spiritual_notification_templates")
public class SpiritualNotificationTemplate extends BaseAuditEntity {

    @Column(name = "template_code", nullable = false, unique = true, length = 64)
    private String templateCode;

    @Enumerated(EnumType.STRING)
    @Column(name = "category", nullable = false, length = 32)
    private SpiritualCategory category;

    @Column(name = "scripture_id", nullable = false)
    private UUID scriptureId;

    @Column(name = "title", nullable = false, length = 120)
    private String title;

    @Column(name = "body", nullable = false, length = 500)
    private String body;

    @Column(name = "spiritual_explanation", nullable = false, length = 600)
    private String spiritualExplanation;

    @Column(name = "suggested_action_label", nullable = false, length = 80)
    private String suggestedActionLabel;

    @Column(name = "suggested_action_route", nullable = false, length = 120)
    private String suggestedActionRoute;

    @Column(name = "tone", nullable = false, length = 32)
    private String tone;

    @Column(name = "language_code", nullable = false, length = 8)
    private String languageCode = "en";

    @Column(name = "active", nullable = false)
    private boolean active = true;

    @Column(name = "approval_status", nullable = false, length = 24)
    private String approvalStatus = "APPROVED";
}

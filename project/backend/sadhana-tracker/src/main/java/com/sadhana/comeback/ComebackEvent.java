package com.sadhana.comeback;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.util.UUID;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "comeback_events")
public class ComebackEvent extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "journey_id")
    private UUID journeyId;

    @Column(name = "event_type", nullable = false, length = 48)
    private String eventType;

    @Column(name = "occurred_at", nullable = false)
    private Instant occurredAt;

    @Column(name = "metadata_json", columnDefinition = "TEXT")
    private String metadataJson;

    public ComebackEvent(UUID userId, UUID journeyId, String eventType, Instant occurredAt, String metadataJson) {
        this.userId = userId;
        this.journeyId = journeyId;
        this.eventType = eventType;
        this.occurredAt = occurredAt;
        this.metadataJson = metadataJson;
    }
}

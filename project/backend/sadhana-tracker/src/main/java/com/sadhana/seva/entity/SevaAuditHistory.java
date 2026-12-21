package com.sadhana.seva.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "seva_audit_history")
public class SevaAuditHistory extends BaseAuditEntity {

    @Column(name = "entity_type", nullable = false, updatable = false, length = 32)
    private String entityType;

    @Column(name = "entity_id", nullable = false, updatable = false)
    private UUID entityId;

    @Column(name = "action", nullable = false, updatable = false, length = 64)
    private String action;

    @Column(name = "actor_id", nullable = false, updatable = false)
    private UUID actorId;

    @Column(name = "actor_name", nullable = false, updatable = false, length = 120)
    private String actorName;

    @Column(name = "previous_value", updatable = false, length = 500)
    private String previousValue;

    @Column(name = "new_value", updatable = false, length = 500)
    private String newValue;

    @Column(name = "reason", updatable = false, length = 500)
    private String reason;

    public SevaAuditHistory(
            String entityType,
            UUID entityId,
            String action,
            UUID actorId,
            String actorName,
            String previousValue,
            String newValue,
            String reason
    ) {
        this.entityType = entityType;
        this.entityId = entityId;
        this.action = action;
        this.actorId = actorId;
        this.actorName = actorName;
        this.previousValue = previousValue;
        this.newValue = newValue;
        this.reason = reason;
    }
}

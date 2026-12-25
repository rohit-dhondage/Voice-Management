package com.sadhana.user.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

/**
 * Immutable audit trail for user profile, mobile, centre, group, and counsellor changes.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "user_audit_history")
public class UserAuditHistory extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false, updatable = false)
    private UUID userId;

    @Column(name = "action", nullable = false, updatable = false, length = 64)
    private String action;

    @Column(name = "actor_id", nullable = false, updatable = false)
    private UUID actorId;

    @Column(name = "actor_name", nullable = false, updatable = false, length = 120)
    private String actorName;

    @Column(name = "actor_type", updatable = false, length = 24)
    private String actorType;

    @Column(name = "previous_value", updatable = false, length = 500)
    private String previousValue;

    @Column(name = "new_value", updatable = false, length = 500)
    private String newValue;

    @Column(name = "reason", updatable = false, length = 500)
    private String reason;

    public UserAuditHistory(
            UUID userId,
            String action,
            UUID actorId,
            String actorName,
            String previousValue,
            String newValue,
            String reason
    ) {
        this(userId, action, actorId, actorName, null, previousValue, newValue, reason);
    }

    public UserAuditHistory(
            UUID userId,
            String action,
            UUID actorId,
            String actorName,
            String actorType,
            String previousValue,
            String newValue,
            String reason
    ) {
        this.userId = userId;
        this.action = action;
        this.actorId = actorId;
        this.actorName = actorName;
        this.actorType = actorType;
        this.previousValue = previousValue;
        this.newValue = newValue;
        this.reason = reason;
    }
}

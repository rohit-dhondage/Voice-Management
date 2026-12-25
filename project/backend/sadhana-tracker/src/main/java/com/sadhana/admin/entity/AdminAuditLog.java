package com.sadhana.admin.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

/**
 * Append-only audit log for every Developer/Admin action.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "admin_audit_logs")
public class AdminAuditLog extends BaseAuditEntity {

    @Column(name = "admin_id", nullable = false)
    private UUID adminId;

    @Column(name = "admin_email", nullable = false, length = 160)
    private String adminEmail;

    @Column(name = "action", nullable = false, length = 64)
    private String action;

    @Column(name = "entity_type", nullable = false, length = 64)
    private String entityType;

    @Column(name = "entity_id")
    private UUID entityId;

    @Column(name = "request_id", length = 64)
    private String requestId;

    @Column(name = "ip", length = 64)
    private String ip;

    @Column(name = "reason", length = 500)
    private String reason;

    @Column(name = "details", length = 1000)
    private String details;

    public AdminAuditLog(
            UUID adminId, String adminEmail, String action,
            String entityType, UUID entityId, String reason, String details) {
        this(adminId, adminEmail, action, entityType, entityId, null, null, reason, details);
    }

    public AdminAuditLog(
            UUID adminId, String adminEmail, String action,
            String entityType, UUID entityId, String requestId, String ip, String reason, String details) {
        this.adminId = adminId;
        this.adminEmail = adminEmail;
        this.action = action;
        this.entityType = entityType;
        this.entityId = entityId;
        this.requestId = requestId;
        this.ip = ip;
        this.reason = reason;
        this.details = details;
    }
}

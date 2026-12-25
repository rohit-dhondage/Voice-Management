package com.sadhana.user.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.util.UUID;

/**
 * Account deletion request submitted via DELETE /api/v1/users/me for Developer processing.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "account_deletion_requests")
public class AccountDeletionRequest extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "status", nullable = false, length = 24)
    private String status = "PENDING";

    @Column(name = "processed_by_admin_id")
    private UUID processedByAdminId;

    @Column(name = "processed_at")
    private Instant processedAt;

    public AccountDeletionRequest(UUID userId, UUID centreId) {
        this.userId = userId;
        this.centreId = centreId;
        this.status = "PENDING";
    }
}

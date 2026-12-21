package com.sadhana.centre.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import com.sadhana.user.entity.User;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.util.UUID;

/**
 * Tracks a centre transfer request requiring two mandatory approvals:
 * 1) Devotee's current assigned counsellor
 * 2) Designated preacher of the destination centre
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "centre_transfer_requests")
public class CentreTransferRequest extends BaseAuditEntity {

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "source_centre_id", nullable = false)
    private Centre sourceCentre;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "destination_centre_id", nullable = false)
    private Centre destinationCentre;

    @Column(name = "current_counsellor_id", nullable = false)
    private UUID currentCounsellorId;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 36)
    private CentreTransferStatus status = CentreTransferStatus.PENDING_CURRENT_COUNSELLOR;

    @Column(name = "reason", length = 500)
    private String reason;

    @Column(name = "decision_reason", length = 500)
    private String decisionReason;

    @Column(name = "counsellor_decided_by_id")
    private UUID counsellorDecidedById;

    @Column(name = "counsellor_decided_at")
    private Instant counsellorDecidedAt;

    @Column(name = "destination_preacher_decided_by_id")
    private UUID destinationPreacherDecidedById;

    @Column(name = "destination_preacher_decided_at")
    private Instant destinationPreacherDecidedAt;

    @Column(name = "generated_unique_id", length = 32)
    private String generatedUniqueId;
}

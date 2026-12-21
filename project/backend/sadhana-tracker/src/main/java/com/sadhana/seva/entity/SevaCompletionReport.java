package com.sadhana.seva.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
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
@Table(name = "seva_completion_reports")
public class SevaCompletionReport extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "assignment_id", nullable = false)
    private UUID assignmentId;

    @Column(name = "devotee_id", nullable = false)
    private UUID devoteeId;

    @Column(name = "completed", nullable = false)
    private boolean completed = true;

    @Column(name = "reported_at", nullable = false)
    private Instant reportedAt;

    @Enumerated(EnumType.STRING)
    @Column(name = "verification_status", nullable = false, length = 32)
    private SevaVerificationStatus verificationStatus = SevaVerificationStatus.AWAITING_VERIFICATION;

    @Column(name = "remarks", length = 500)
    private String remarks;

    @Column(name = "rejection_reason", length = 500)
    private String rejectionReason;

    @Column(name = "verified_by_id")
    private UUID verifiedById;

    @Column(name = "verified_at")
    private Instant verifiedAt;
}

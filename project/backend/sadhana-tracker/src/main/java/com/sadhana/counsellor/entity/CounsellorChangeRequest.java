package com.sadhana.counsellor.entity;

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

/**
 * Represents a devotee's request to change their assigned counsellor.
 * Only the current assigned counsellor can approve or reject this request.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "counsellor_change_requests")
public class CounsellorChangeRequest extends BaseAuditEntity {

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "devotee_id", nullable = false)
    private User devotee;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "current_counsellor_id", nullable = false)
    private User currentCounsellor;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "requested_counsellor_id", nullable = false)
    private User requestedCounsellor;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 24)
    private CounsellorChangeStatus status = CounsellorChangeStatus.PENDING;

    @Column(name = "reason", length = 500)
    private String reason;

    @Column(name = "decision_reason", length = 500)
    private String decisionReason;

    @Column(name = "reviewed_at")
    private Instant reviewedAt;
}

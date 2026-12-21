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

import java.time.LocalDate;
import java.util.UUID;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "seva_assignment_change_requests")
public class SevaAssignmentChangeRequest extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "assignment_id", nullable = false)
    private UUID assignmentId;

    @Column(name = "devotee_id", nullable = false)
    private UUID devoteeId;

    @Column(name = "requested_slot_id")
    private UUID requestedSlotId;

    @Column(name = "requested_date")
    private LocalDate requestedDate;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 24)
    private SevaChangeRequestStatus status = SevaChangeRequestStatus.PENDING;

    @Column(name = "reason", nullable = false, length = 500)
    private String reason;

    @Column(name = "decision_reason", length = 500)
    private String decisionReason;
}

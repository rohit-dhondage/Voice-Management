package com.sadhana.seva.entity;

import com.sadhana.common.entity.BaseAuditEntity;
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

import java.time.LocalDate;
import java.util.UUID;

@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "seva_assignments")
public class SevaAssignment extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "devotee_id", nullable = false)
    private UUID devoteeId;

    @Column(name = "devotee_name", nullable = false, length = 120)
    private String devoteeName;

    @Column(name = "seva_id", nullable = false)
    private UUID sevaId;

    @Column(name = "seva_name", nullable = false, length = 120)
    private String sevaName;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "slot_id")
    private SevaSlot slot;

    @Column(name = "assignment_date", nullable = false)
    private LocalDate assignmentDate;

    @Column(name = "request_id")
    private UUID requestId;

    @Column(name = "offering_alert_sent", nullable = false)
    private boolean offeringAlertSent = false;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 32)
    private SevaAssignmentStatus status = SevaAssignmentStatus.ASSIGNED;
}

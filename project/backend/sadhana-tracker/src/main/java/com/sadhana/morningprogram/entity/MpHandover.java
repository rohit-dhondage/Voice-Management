package com.sadhana.morningprogram.entity;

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

/**
 * Temporary Morning Program Incharge handover delegation while original holder is away/on break.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "mp_handovers")
public class MpHandover extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "from_devotee_id", nullable = false)
    private UUID fromDevoteeId;

    @Column(name = "from_devotee_name", nullable = false, length = 120)
    private String fromDevoteeName;

    @Column(name = "to_devotee_id", nullable = false)
    private UUID toDevoteeId;

    @Column(name = "to_devotee_name", nullable = false, length = 120)
    private String toDevoteeName;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 16)
    private MpHandoverStatus status = MpHandoverStatus.PENDING;

    @Column(name = "note", length = 500)
    private String note;

    @Column(name = "rejection_reason", length = 500)
    private String rejectionReason;

    @Column(name = "decided_at")
    private Instant decidedAt;

    @Column(name = "reclaimed_at")
    private Instant reclaimedAt;
}

package com.sadhana.im.entity;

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
 * Tracks IM (In-charge/Manager) appointments per centre.
 * Only a DEVOTEE account (never a PREACHER) may be appointed IM.
 * Outgoing IM appointment must formally end before a new IM takes over.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "im_appointments")
public class ImAppointment extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "devotee_id", nullable = false)
    private UUID devoteeId;

    @Column(name = "devotee_name", nullable = false, length = 120)
    private String devoteeName;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 16)
    private ImAppointmentStatus status = ImAppointmentStatus.ACTIVE;

    @Column(name = "started_at", nullable = false)
    private Instant startedAt;

    @Column(name = "ended_at")
    private Instant endedAt;

    @Column(name = "appointed_by_id", nullable = false)
    private UUID appointedById;

    @Column(name = "ended_by_id")
    private UUID endedById;

    @Column(name = "notes", length = 500)
    private String notes;

    @Column(name = "termination_reason", length = 500)
    private String terminationReason;
}

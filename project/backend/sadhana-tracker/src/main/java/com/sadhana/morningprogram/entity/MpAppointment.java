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
 * Tracks active and historical Morning Program Incharge appointments per centre.
 * Enforces single active designation per devotee and at most one MAIN + one BACKUP per centre.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "mp_appointments")
public class MpAppointment extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "devotee_id", nullable = false)
    private UUID devoteeId;

    @Column(name = "devotee_name", nullable = false, length = 120)
    private String devoteeName;

    @Column(name = "devotee_unique_id", nullable = false, length = 32)
    private String devoteeUniqueId;

    @Enumerated(EnumType.STRING)
    @Column(name = "appointment_type", nullable = false, length = 16)
    private MpAppointmentType appointmentType = MpAppointmentType.MAIN;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 16)
    private MpAppointmentStatus status = MpAppointmentStatus.ACTIVE;

    @Column(name = "appointed_by_id", nullable = false)
    private UUID appointedById;

    @Column(name = "appointed_by_name", nullable = false, length = 120)
    private String appointedByName;

    @Column(name = "started_at", nullable = false)
    private Instant startedAt;

    @Column(name = "ended_at")
    private Instant endedAt;

    @Column(name = "end_reason", length = 500)
    private String endReason;
}

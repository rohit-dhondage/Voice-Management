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
@Table(name = "seva_requests")
public class SevaRequest extends BaseAuditEntity {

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

    @Column(name = "slot_id", nullable = false)
    private UUID slotId;

    @Column(name = "slot_name", nullable = false, length = 80)
    private String slotName;

    @Column(name = "requested_date", nullable = false)
    private LocalDate requestedDate;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 32)
    private SevaRequestStatus status = SevaRequestStatus.PENDING;

    @Column(name = "remarks", length = 500)
    private String remarks;
}

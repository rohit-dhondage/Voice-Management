package com.sadhana.morningprogram.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Tracks sent combined Morning Program notifications to enforce:
 * - At most one notification per devotee per date
 * - Template rotation history per (devotee, category)
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(
        name = "mp_notification_logs",
        uniqueConstraints = @UniqueConstraint(columnNames = {"devotee_id", "attendance_date"})
)
public class MpNotificationLog extends BaseAuditEntity {

    @Column(name = "devotee_id", nullable = false)
    private UUID devoteeId;

    @Column(name = "attendance_date", nullable = false)
    private LocalDate attendanceDate;

    @Column(name = "category", nullable = false, length = 32)
    private String category;

    @Column(name = "template_index", nullable = false)
    private int templateIndex;

    @Column(name = "signature", nullable = false, length = 500)
    private String signature;
}

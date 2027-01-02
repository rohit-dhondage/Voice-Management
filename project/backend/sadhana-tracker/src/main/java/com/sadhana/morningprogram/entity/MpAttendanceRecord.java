package com.sadhana.morningprogram.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Daily Morning Program attendance record per (centre, devotee, activity, date).
 * Includes {@code onBreakSnapshot} so toggling break later never rewrites history.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(
        name = "mp_attendance_records",
        uniqueConstraints = @UniqueConstraint(
                columnNames = {"centre_id", "devotee_id", "activity_id", "attendance_date"}
        )
)
public class MpAttendanceRecord extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "devotee_id", nullable = false)
    private UUID devoteeId;

    @Column(name = "activity_id", nullable = false)
    private UUID activityId;

    @Column(name = "attendance_date", nullable = false)
    private LocalDate attendanceDate;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 16)
    private MpAttendanceStatus status = MpAttendanceStatus.UNMARKED;

    @Enumerated(EnumType.STRING)
    @Column(name = "reason", length = 32)
    private MpAbsenceReason reason;

    @Column(name = "custom_note", length = 300)
    private String customNote;

    @Column(name = "on_break_snapshot", nullable = false)
    private boolean onBreakSnapshot = false;

    @Column(name = "marked_by_id")
    private UUID markedById;
}

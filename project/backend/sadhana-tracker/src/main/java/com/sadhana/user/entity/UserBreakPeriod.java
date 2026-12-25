package com.sadhana.user.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Tracks self-service On Break intervals (IST dates) for weekly Seva minimum calculations.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "user_break_periods")
public class UserBreakPeriod extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "start_date_ist", nullable = false)
    private LocalDate startDateIst;

    @Column(name = "end_date_ist")
    private LocalDate endDateIst;

    public UserBreakPeriod(UUID userId, LocalDate startDateIst) {
        this.userId = userId;
        this.startDateIst = startDateIst;
    }
}

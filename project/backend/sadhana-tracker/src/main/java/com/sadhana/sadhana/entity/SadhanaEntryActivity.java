package com.sadhana.sadhana.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

/**
 * Individual activity value and backend-calculated marks within a {@link SadhanaEntry}.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "sadhana_entry_activities")
public class SadhanaEntryActivity extends BaseAuditEntity {

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "entry_id", nullable = false)
    private SadhanaEntry entry;

    @Column(name = "activity_id", nullable = false)
    private UUID activityId;

    @Column(name = "activity_code", nullable = false, length = 64)
    private String activityCode;

    @Column(name = "activity_name", nullable = false, length = 120)
    private String activityName;

    @Column(name = "raw_value", nullable = false, length = 100)
    private String rawValue;

    @Column(name = "calculated_marks", nullable = false)
    private double calculatedMarks;
}

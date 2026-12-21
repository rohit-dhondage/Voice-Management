package com.sadhana.sadhana.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

/**
 * Daily Sadhana Card entry for a devotee.
 * Historical entries can never be deleted; weekly scores lock permanently at Monday 11:59 PM IST.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(
        name = "sadhana_entries",
        uniqueConstraints = @UniqueConstraint(columnNames = {"user_id", "entry_date"})
)
public class SadhanaEntry extends BaseAuditEntity {

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "group_code", nullable = false, length = 32)
    private String groupCode;

    @Column(name = "entry_date", nullable = false)
    private LocalDate entryDate;

    @Column(name = "week_start_date", nullable = false)
    private LocalDate weekStartDate;

    @Column(name = "submitted_at", nullable = false, updatable = false)
    private Instant submittedAt;

    @Column(name = "card_filling_marks", nullable = false)
    private double cardFillingMarks;

    @Column(name = "calculated_score", nullable = false)
    private double calculatedScore;

    @Column(name = "locked", nullable = false)
    private boolean locked = false;

    @Column(name = "locked_at")
    private Instant lockedAt;

    @Column(name = "remarks", length = 500)
    private String remarks;

    @OneToMany(mappedBy = "entry", cascade = CascadeType.ALL, orphanRemoval = true)
    private List<SadhanaEntryActivity> activities = new ArrayList<>();

    public void replaceActivities(List<SadhanaEntryActivity> newActivities) {
        this.activities.clear();
        for (SadhanaEntryActivity act : newActivities) {
            act.setEntry(this);
            this.activities.add(act);
        }
    }
}

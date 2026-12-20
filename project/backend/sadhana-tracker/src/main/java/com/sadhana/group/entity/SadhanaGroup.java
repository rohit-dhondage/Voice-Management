package com.sadhana.group.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Represents one of the four Sadhana groups (Nakula, Arjuna, Bhima, Yudhishtir).
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "sadhana_groups")
public class SadhanaGroup extends BaseAuditEntity {

    @Column(name = "code", nullable = false, unique = true, length = 32)
    private String code;

    @Column(name = "name", nullable = false, length = 64)
    private String name;

    @Column(name = "display_order", nullable = false)
    private int displayOrder;

    @Column(name = "default_weekly_seva_requirement", nullable = false)
    private int defaultWeeklySevaRequirement;

    @Column(name = "active", nullable = false)
    private boolean active = true;

    public SadhanaGroup(String code, String name, int displayOrder, int defaultWeeklySevaRequirement) {
        this.code = code;
        this.name = name;
        this.displayOrder = displayOrder;
        this.defaultWeeklySevaRequirement = defaultWeeklySevaRequirement;
        this.active = true;
    }
}

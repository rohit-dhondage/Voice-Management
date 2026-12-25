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
@Table(name = "seva_catalogue_items")
public class SevaCatalogueItem extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "name", nullable = false, length = 120)
    private String name;

    @Column(name = "description", length = 500)
    private String description;

    @Column(name = "capacity_per_day", nullable = false)
    private int capacityPerDay = 1;

    @Column(name = "max_days_per_week")
    private Integer maxDaysPerWeek;

    @Enumerated(EnumType.STRING)
    @Column(name = "offering_window_type", nullable = false, length = 32)
    private OfferingWindowType offeringWindowType = OfferingWindowType.NONE;

    @Column(name = "is_custom", nullable = false)
    private boolean custom = false;

    @Column(name = "custom_date")
    private LocalDate customDate;

    @Column(name = "created_by_user_id")
    private UUID createdByUserId;

    @Column(name = "active", nullable = false)
    private boolean active = true;

    public SevaCatalogueItem(UUID centreId, String name, String description, OfferingWindowType offeringWindowType) {
        this(centreId, name, description, 1, null, offeringWindowType);
    }

    public SevaCatalogueItem(
            UUID centreId,
            String name,
            String description,
            int capacityPerDay,
            Integer maxDaysPerWeek,
            OfferingWindowType offeringWindowType
    ) {
        this.centreId = centreId;
        this.name = name;
        this.description = description;
        this.capacityPerDay = capacityPerDay;
        this.maxDaysPerWeek = maxDaysPerWeek;
        this.offeringWindowType = offeringWindowType;
        this.custom = false;
        this.active = true;
    }
}

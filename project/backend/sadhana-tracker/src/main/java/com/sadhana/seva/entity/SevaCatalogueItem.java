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

    @Enumerated(EnumType.STRING)
    @Column(name = "offering_window_type", nullable = false, length = 32)
    private OfferingWindowType offeringWindowType = OfferingWindowType.NONE;

    @Column(name = "active", nullable = false)
    private boolean active = true;

    public SevaCatalogueItem(UUID centreId, String name, String description, OfferingWindowType offeringWindowType) {
        this.centreId = centreId;
        this.name = name;
        this.description = description;
        this.offeringWindowType = offeringWindowType;
        this.active = true;
    }
}

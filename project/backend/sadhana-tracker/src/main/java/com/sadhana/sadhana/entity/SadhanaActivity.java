package com.sadhana.sadhana.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Defines a Sadhana Card activity from the approved workbook.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "sadhana_activities")
public class SadhanaActivity extends BaseAuditEntity {

    @Column(name = "code", nullable = false, unique = true, length = 64)
    private String code;

    @Column(name = "name", nullable = false, length = 120)
    private String name;

    @Enumerated(EnumType.STRING)
    @Column(name = "category", nullable = false, length = 32)
    private SadhanaCategory category;

    @Enumerated(EnumType.STRING)
    @Column(name = "value_type", nullable = false, length = 20)
    private ActivityValueType valueType;

    @Enumerated(EnumType.STRING)
    @Column(name = "unit", nullable = false, length = 20)
    private ActivityUnit unit;

    @Column(name = "allowed_values", length = 200)
    private String allowedValues;

    @Column(name = "min_value")
    private Double minValue;

    @Column(name = "max_value")
    private Double maxValue;

    @Column(name = "display_order", nullable = false)
    private int displayOrder;

    @Column(name = "active", nullable = false)
    private boolean active = true;

    public SadhanaActivity(
            String code,
            String name,
            SadhanaCategory category,
            ActivityValueType valueType,
            ActivityUnit unit,
            String allowedValues,
            Double minValue,
            Double maxValue,
            int displayOrder
    ) {
        this.code = code;
        this.name = name;
        this.category = category;
        this.valueType = valueType;
        this.unit = unit;
        this.allowedValues = allowedValues;
        this.minValue = minValue;
        this.maxValue = maxValue;
        this.displayOrder = displayOrder;
        this.active = true;
    }
}

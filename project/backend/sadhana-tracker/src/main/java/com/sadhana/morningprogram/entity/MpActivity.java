package com.sadhana.morningprogram.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

/**
 * Per-centre configurable Morning Program activity (seeded with Mangal Arati,
 * Narasimha Arati, Tulsi Arati, Morning Class). Removal soft-deactivates via {@code active = false}.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(
        name = "mp_activities",
        uniqueConstraints = @UniqueConstraint(columnNames = {"centre_id", "code"})
)
public class MpActivity extends BaseAuditEntity {

    @Column(name = "centre_id", nullable = false)
    private UUID centreId;

    @Column(name = "code", nullable = false, length = 50)
    private String code;

    @Column(name = "name", nullable = false, length = 100)
    private String name;

    @Column(name = "sadhana_cross_check_code", length = 64)
    private String sadhanaCrossCheckCode;

    @Column(name = "display_order", nullable = false)
    private int displayOrder = 1;

    @Column(name = "active", nullable = false)
    private boolean active = true;
}

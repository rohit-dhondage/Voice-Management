package com.sadhana.admin.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Configurable per-request-type SLA threshold (days) for Developer override eligibility.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "override_sla_configs")
public class OverrideSlaConfig extends BaseAuditEntity {

    @Column(name = "request_type", nullable = false, unique = true, length = 40)
    private String requestType;

    @Column(name = "sla_days", nullable = false)
    private long slaDays = 7L;

    public OverrideSlaConfig(String requestType, long slaDays) {
        this.requestType = requestType;
        this.slaDays = slaDays;
    }
}

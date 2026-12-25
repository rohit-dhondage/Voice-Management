package com.sadhana.admin.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Persistent global app configuration editable from the Developer console.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "app_config_settings")
public class AppConfigEntity extends BaseAuditEntity {

    @Column(name = "config_key", nullable = false, unique = true, length = 32)
    private String configKey = "GLOBAL";

    @Column(name = "minimum_app_version", nullable = false, length = 32)
    private String minimumAppVersion = "1.0.0";

    @Column(name = "maintenance_mode", nullable = false)
    private boolean maintenanceMode = false;

    @Column(name = "maintenance_message", length = 500)
    private String maintenanceMessage;
}

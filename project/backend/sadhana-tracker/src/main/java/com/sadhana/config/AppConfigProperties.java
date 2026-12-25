package com.sadhana.config;

import lombok.Getter;
import lombok.Setter;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

/**
 * Client version and maintenance flags exposed via {@code GET /api/v1/app/config}.
 */
@Getter
@Setter
@Component
@ConfigurationProperties(prefix = "app.client")
public class AppConfigProperties {

    private String minimumAppVersion = "1.0.0";
    private boolean maintenanceMode = false;
}

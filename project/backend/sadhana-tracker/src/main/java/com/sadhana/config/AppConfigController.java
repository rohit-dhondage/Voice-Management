package com.sadhana.config;

import com.sadhana.admin.repository.AppConfigRepository;
import com.sadhana.common.response.ApiResponse;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;

/**
 * Public app configuration endpoint for clock sync, version checks, and maintenance mode.
 */
@RestController
@RequestMapping("/api/v1/app")
public class AppConfigController {

    private final AppConfigProperties appConfigProperties;
    private final AppConfigRepository appConfigRepository;

    public AppConfigController(
            AppConfigProperties appConfigProperties,
            AppConfigRepository appConfigRepository
    ) {
        this.appConfigProperties = appConfigProperties;
        this.appConfigRepository = appConfigRepository;
    }

    @GetMapping("/config")
    public ApiResponse<AppConfigData> getAppConfig() {
        var dbCfg = appConfigRepository.findByConfigKey("GLOBAL").orElse(null);
        String minVersion = dbCfg != null ? dbCfg.getMinimumAppVersion() : appConfigProperties.getMinimumAppVersion();
        boolean maintenance = dbCfg != null ? dbCfg.isMaintenanceMode() : appConfigProperties.isMaintenanceMode();
        String message = dbCfg != null ? dbCfg.getMaintenanceMessage() : null;
        return ApiResponse.ok(
                "App configuration retrieved",
                new AppConfigData(Instant.now(), minVersion, maintenance, message)
        );
    }
}

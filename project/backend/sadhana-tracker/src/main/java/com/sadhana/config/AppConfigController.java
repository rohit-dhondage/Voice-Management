package com.sadhana.config;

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

    public AppConfigController(AppConfigProperties appConfigProperties) {
        this.appConfigProperties = appConfigProperties;
    }

    @GetMapping("/config")
    public ApiResponse<AppConfigData> getAppConfig() {
        return ApiResponse.ok(
                "App configuration retrieved",
                new AppConfigData(
                        Instant.now(),
                        appConfigProperties.getMinimumAppVersion(),
                        appConfigProperties.isMaintenanceMode()
                )
        );
    }
}

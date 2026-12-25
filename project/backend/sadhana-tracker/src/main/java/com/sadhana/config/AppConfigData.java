package com.sadhana.config;

import java.time.Instant;

/**
 * Public app startup configuration payload.
 */
public record AppConfigData(
        Instant serverTimeUtc,
        String minimumAppVersion,
        boolean maintenanceMode,
        String maintenanceMessage
) {
    public AppConfigData(Instant serverTimeUtc, String minimumAppVersion, boolean maintenanceMode) {
        this(serverTimeUtc, minimumAppVersion, maintenanceMode, null);
    }
}

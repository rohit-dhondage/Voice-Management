package com.sadhana.config;

import jakarta.annotation.PostConstruct;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.stereotype.Component;

/**
 * Fail-fast startup guard ensuring dev-only fixed OTP/TOTP switches
 * can never be enabled outside the 'dev' Spring profile.
 */
@Component
public class DevSafetyGuard {

    private final Environment environment;
    private final boolean devFixedCodesEnabled;

    public DevSafetyGuard(
            Environment environment,
            @Value("${app.dev.fixed-codes.enabled:false}") boolean devFixedCodesEnabled
    ) {
        this.environment = environment;
        this.devFixedCodesEnabled = devFixedCodesEnabled;
    }

    @PostConstruct
    public void verifySafeProfile() {
        if (devFixedCodesEnabled && !environment.acceptsProfiles(Profiles.of("dev"))) {
            throw new IllegalStateException(
                    "SECURITY VIOLATION: app.dev.fixed-codes.enabled=true is forbidden outside the 'dev' profile.");
        }
    }
}

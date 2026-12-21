package com.sadhana.config;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.jpa.repository.config.EnableJpaAuditing;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Enables JPA auditing, scheduled jobs, and typed application properties.
 */
@Configuration
@EnableJpaAuditing
@EnableScheduling
@EnableConfigurationProperties({JwtProperties.class, OtpProperties.class})
public class JpaConfig {
}

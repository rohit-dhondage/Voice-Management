package com.sadhana.config;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.jpa.repository.config.EnableJpaAuditing;

/**
 * Enables JPA auditing for entity timestamps and registers application properties.
 */
@Configuration
@EnableJpaAuditing
@EnableConfigurationProperties({JwtProperties.class, OtpProperties.class})
public class JpaConfig {
}

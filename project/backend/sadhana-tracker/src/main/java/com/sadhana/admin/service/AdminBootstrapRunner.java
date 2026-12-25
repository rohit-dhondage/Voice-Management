package com.sadhana.admin.service;

import com.sadhana.admin.entity.AdminUser;
import com.sadhana.admin.repository.AdminUserRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.env.Environment;
import org.springframework.core.env.Profiles;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import java.security.SecureRandom;

/**
 * CLI bootstrap runner (--admin.bootstrap=create|reset-password|reset-totp)
 * and startup warning if fewer than 2 active admins exist outside dev.
 */
@Slf4j
@Component
public class AdminBootstrapRunner implements CommandLineRunner {

    private static final String BASE32 = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
    private static final SecureRandom RANDOM = new SecureRandom();

    private final AdminUserRepository adminUserRepository;
    private final PasswordEncoder passwordEncoder;
    private final Environment environment;

    public AdminBootstrapRunner(
            AdminUserRepository adminUserRepository,
            PasswordEncoder passwordEncoder,
            Environment environment
    ) {
        this.adminUserRepository = adminUserRepository;
        this.passwordEncoder = passwordEncoder;
        this.environment = environment;
    }

    @Override
    public void run(String... args) {
        String mode = environment.getProperty("admin.bootstrap");
        if (mode != null && !mode.isBlank()) {
            handleBootstrap(mode.trim().toLowerCase());
        }

        if (!environment.acceptsProfiles(Profiles.of("dev"))) {
            long activeCount = adminUserRepository.findAll().stream().filter(AdminUser::isActive).count();
            if (activeCount < 2) {
                log.warn("SECURITY WARNING: Fewer than 2 active Developer/Admin accounts exist (count={}).", activeCount);
            }
        }
    }

    private void handleBootstrap(String mode) {
        String email = environment.getProperty("admin.bootstrap.email");
        String password = environment.getProperty("admin.bootstrap.password");
        String fullName = environment.getProperty("admin.bootstrap.name", "VOICE Developer");

        if (email == null || email.isBlank()) {
            throw new IllegalArgumentException("admin.bootstrap.email is required");
        }

        switch (mode) {
            case "create" -> {
                if (password == null || password.length() < 8) {
                    throw new IllegalArgumentException("admin.bootstrap.password (min 8 chars) is required");
                }
                String secret = generateTotpSecret();
                AdminUser admin = new AdminUser();
                admin.setEmail(email.trim());
                admin.setFullName(fullName.trim());
                admin.setPasswordHash(passwordEncoder.encode(password));
                admin.setTotpSecret(secret);
                admin.setActive(true);
                adminUserRepository.save(admin);
                printOtpAuthUri(email.trim(), secret);
            }
            case "reset-password" -> {
                if (password == null || password.length() < 8) {
                    throw new IllegalArgumentException("admin.bootstrap.password (min 8 chars) is required");
                }
                AdminUser admin = adminUserRepository.findByEmailIgnoreCase(email.trim())
                        .orElseThrow(() -> new IllegalArgumentException("Admin not found: " + email));
                admin.setPasswordHash(passwordEncoder.encode(password));
                admin.setFailedLoginAttempts(0);
                admin.setLockedUntil(null);
                adminUserRepository.save(admin);
                log.info("Admin password reset for {}", email.trim());
            }
            case "reset-totp" -> {
                AdminUser admin = adminUserRepository.findByEmailIgnoreCase(email.trim())
                        .orElseThrow(() -> new IllegalArgumentException("Admin not found: " + email));
                String secret = generateTotpSecret();
                admin.setTotpSecret(secret);
                adminUserRepository.save(admin);
                printOtpAuthUri(email.trim(), secret);
            }
            default -> throw new IllegalArgumentException("Unsupported --admin.bootstrap mode: " + mode);
        }
    }

    private void printOtpAuthUri(String email, String secret) {
        String uri = "otpauth://totp/VOICE-Admin:" + email + "?secret=" + secret + "&issuer=VOICE-Admin";
        log.info("ADMIN TOTP ENROLMENT URI (save now, printed once): {}", uri);
    }

    private String generateTotpSecret() {
        StringBuilder sb = new StringBuilder(16);
        for (int i = 0; i < 16; i++) {
            sb.append(BASE32.charAt(RANDOM.nextInt(BASE32.length())));
        }
        return sb.toString();
    }
}

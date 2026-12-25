package com.sadhana;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sadhana.admin.entity.AdminUser;
import com.sadhana.admin.repository.AdminUserRepository;
import com.sadhana.admin.security.AdminJwtService;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.admin.security.TotpSecretEncryptor;
import com.sadhana.admin.security.TotpVerifier;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.security.JwtTokenProvider;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.ByteBuffer;
import java.time.Instant;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class SecurityAndTokenIsolationTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private JwtTokenProvider mobileJwtProvider;
    @Autowired private AdminJwtService adminJwtService;
    @Autowired private AdminUserRepository adminUserRepository;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private TotpVerifier totpVerifier;
    @Autowired private TotpSecretEncryptor totpEncryptor;
    @Autowired private ObjectMapper objectMapper;

    private AdminUser admin;

    @BeforeEach
    void setup() {
        admin = adminUserRepository.findByEmailIgnoreCase("sec-admin@test.local").orElseGet(() -> {
            AdminUser a = new AdminUser();
            a.setEmail("sec-admin@test.local");
            a.setFullName("Sec Admin");
            a.setPasswordHash(passwordEncoder.encode("StrongPass123"));
            a.setTotpSecret("JBSWY3DPEHPK3PXP");
            a.setActive(true);
            return adminUserRepository.save(a);
        });
        admin.setFailedLoginAttempts(0);
        admin.setLockedUntil(null);
        adminUserRepository.save(admin);
    }

    @Test
    void mobileTokenRejectedOnAdminEndpointsAndViceVersa() throws Exception {
        String mobileToken = mobileJwtProvider.generateAccessToken(
                new AuthenticatedUser(UUID.randomUUID(), UUID.randomUUID(), "PREACHER", false));
        String adminToken = adminJwtService.generateAdminAccessToken(
                new AdminPrincipal(admin.getId(), admin.getEmail(), admin.getFullName()));

        mockMvc.perform(get("/api/v1/admin/me")
                        .header("Authorization", "Bearer " + mobileToken))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(get("/api/v1/users/me")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void adminLockoutAfterFiveWrongPasswordsAndTotpEncryptionWorks() throws Exception {
        String encrypted = totpEncryptor.convertToDatabaseColumn("JBSWY3DPEHPK3PXP");
        assertThat(encrypted).startsWith("enc:v1:");
        assertThat(totpEncryptor.convertToEntityAttribute(encrypted)).isEqualTo("JBSWY3DPEHPK3PXP");

        for (int i = 0; i < 5; i++) {
            mockMvc.perform(post("/api/v1/admin/auth/login")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"email\":\"sec-admin@test.local\",\"password\":\"WrongPass123\"}"))
                    .andExpect(status().isUnauthorized());
        }

        mockMvc.perform(post("/api/v1/admin/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"sec-admin@test.local\",\"password\":\"StrongPass123\"}"))
                .andExpect(status().isLocked());
    }

    @Test
    void adminLoginMfaVerifyRefreshRotationAndLogout() throws Exception {
        MvcResult loginRes = mockMvc.perform(post("/api/v1/admin/auth/login")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"sec-admin@test.local\",\"password\":\"StrongPass123\"}"))
                .andExpect(status().isOk())
                .andReturn();
        String challenge = objectMapper.readTree(loginRes.getResponse().getContentAsString())
                .at("/data/challengeToken").asText();

        String totp = currentTotp("JBSWY3DPEHPK3PXP");
        assertThat(totpVerifier.verify("JBSWY3DPEHPK3PXP", totp)).isTrue();

        MvcResult mfaRes = mockMvc.perform(post("/api/v1/admin/auth/mfa/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"challengeToken\":\"" + challenge + "\",\"totpCode\":\"" + totp + "\"}"))
                .andExpect(status().isOk())
                .andReturn();

        // Single-use challenge token cannot be reused
        mockMvc.perform(post("/api/v1/admin/auth/mfa/verify")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"challengeToken\":\"" + challenge + "\",\"totpCode\":\"" + totp + "\"}"))
                .andExpect(status().isUnauthorized());

        JsonNode mfaJson = objectMapper.readTree(mfaRes.getResponse().getContentAsString());
        String refresh1 = mfaJson.at("/data/refreshToken").asText();

        MvcResult refreshRes = mockMvc.perform(post("/api/v1/admin/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + refresh1 + "\"}"))
                .andExpect(status().isOk())
                .andReturn();
        String refresh2 = objectMapper.readTree(refreshRes.getResponse().getContentAsString())
                .at("/data/refreshToken").asText();
        assertThat(refresh2).isNotEqualTo(refresh1);

        // Old rotated refresh token is rejected
        mockMvc.perform(post("/api/v1/admin/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + refresh1 + "\"}"))
                .andExpect(status().isUnauthorized());

        mockMvc.perform(post("/api/v1/admin/auth/logout")
                        .header("Authorization", "Bearer " + mfaJson.at("/data/accessToken").asText())
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + refresh2 + "\"}"))
                .andExpect(status().isOk());

        mockMvc.perform(post("/api/v1/admin/auth/refresh")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"refreshToken\":\"" + refresh2 + "\"}"))
                .andExpect(status().isUnauthorized());
    }

    private String currentTotp(String base32Secret) throws Exception {
        String alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        byte[] key = new byte[(base32Secret.length() * 5) / 8];
        int buffer = 0, bits = 0, idx = 0;
        for (char c : base32Secret.toCharArray()) {
            buffer = (buffer << 5) | alphabet.indexOf(c);
            bits += 5;
            if (bits >= 8) {
                key[idx++] = (byte) ((buffer >> (bits - 8)) & 0xFF);
                bits -= 8;
            }
        }
        long step = Instant.now().getEpochSecond() / 30L;
        Mac mac = Mac.getInstance("HmacSHA1");
        mac.init(new SecretKeySpec(key, "HmacSHA1"));
        byte[] hash = mac.doFinal(ByteBuffer.allocate(8).putLong(step).array());
        int off = hash[hash.length - 1] & 0x0F;
        int bin = ((hash[off] & 0x7F) << 24) | ((hash[off + 1] & 0xFF) << 16)
                | ((hash[off + 2] & 0xFF) << 8) | (hash[off + 3] & 0xFF);
        return String.format("%06d", bin % 1_000_000);
    }
}

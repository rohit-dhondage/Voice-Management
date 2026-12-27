package com.sadhana;

import com.sadhana.admin.entity.AdminUser;
import com.sadhana.admin.repository.AdminUserRepository;
import com.sadhana.admin.security.AdminJwtService;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.group.repository.SadhanaGroupRepository;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.security.JwtTokenProvider;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDate;
import java.util.UUID;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ContractAndErrorHandlingTest {

    @Autowired private MockMvc mockMvc;
    @Autowired private JwtTokenProvider mobileJwtProvider;
    @Autowired private UserRepository userRepository;
    @Autowired private CentreRepository centreRepository;
    @Autowired private SadhanaGroupRepository groupRepository;

    @Autowired private AdminJwtService adminJwtService;
    @Autowired private AdminUserRepository adminUserRepository;
    private String devoteeToken;
    private String imToken;
    private String adminToken;

    @BeforeEach
    void setupUsers() {
        Centre centre = centreRepository.findAll().stream().findFirst().orElseThrow();
        SadhanaGroup nakula = groupRepository.findByCodeIgnoreCase("NAKULA").orElseThrow();

        User devotee = userRepository.findByMobileNumber("+919800000011").orElseGet(() -> {
            User u = new User();
            u.setUniqueId("TST-00011");
            u.setFullName("Contract Test Devotee");
            u.setMobileNumber("+919800000011");
            u.setRole(UserRole.DEVOTEE);
            u.setCentre(centre);
            u.setGroup(nakula);
            u.setResidenceStatus(ResidenceStatus.ACTIVE_RESIDENT);
            u.setAccountStatus(AccountStatus.ACTIVE);
            return userRepository.save(u);
        });
        devoteeToken = mobileJwtProvider.generateAccessToken(
                new AuthenticatedUser(devotee.getId(), centre.getId(), "DEVOTEE", false));

        User im = userRepository.findByMobileNumber("+919800000012").orElseGet(() -> {
            User u = new User();
            u.setUniqueId("TST-00012");
            u.setFullName("Contract Test IM");
            u.setMobileNumber("+919800000012");
            u.setRole(UserRole.DEVOTEE);
            u.setActiveIm(true);
            u.setCentre(centre);
            u.setGroup(nakula);
            u.setResidenceStatus(ResidenceStatus.ACTIVE_RESIDENT);
            u.setAccountStatus(AccountStatus.ACTIVE);
            return userRepository.save(u);
        });
        imToken = mobileJwtProvider.generateAccessToken(
                new AuthenticatedUser(im.getId(), centre.getId(), "DEVOTEE", true));

        AdminUser admin = adminUserRepository.findByEmailIgnoreCase("contract-admin@test.local")
                .orElseGet(() -> {
                    AdminUser a = new AdminUser();
                    a.setEmail("contract-admin@test.local");
                    a.setFullName("Contract Admin");
                    a.setPasswordHash("hash");
                    a.setTotpSecret("JBSWY3DPEHPK3PXP");
                    a.setActive(true);
                    return adminUserRepository.save(a);
                });
        adminToken = adminJwtService.generateAdminAccessToken(
                new AdminPrincipal(admin.getId(), admin.getEmail(), admin.getFullName()));
    }

    @Test
    void unknownRouteAndWrongMethodReturn404And405InsteadOf500() throws Exception {
        mockMvc.perform(get("/api/v1/does-not-exist")
                        .header("Authorization", "Bearer " + devoteeToken))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RESOURCE_NOT_FOUND"));

        mockMvc.perform(post("/api/v1/app/config"))
                .andExpect(status().isMethodNotAllowed())
                .andExpect(jsonPath("$.code").value("METHOD_NOT_ALLOWED"));
    }

    @Test
    void sadhanaCurrentWeekMatchesOpenApiFieldNames() throws Exception {
        mockMvc.perform(get("/api/v1/sadhana/me/current-week")
                        .header("Authorization", "Bearer " + devoteeToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.categorySummaries[0].marksObtained").exists())
                .andExpect(jsonPath("$.data.weeklyTargetProgress[0].totalSoFar").exists())
                .andExpect(jsonPath("$.data.weeklyTargetProgress[0].weeklyTarget").exists())
                .andExpect(jsonPath("$.data.weeklyTargetProgress[0].marksSoFar").exists());
    }

    @Test
    void customSevaCreateUpdateAndDeleteFlowWorks() throws Exception {
        String futureDate = LocalDate.now().plusDays(2).toString();
        String createBody = """
                {
                  "name": "Festival Decoration",
                  "description": "Hall flowers",
                  "sevaDate": "%s",
                  "capacityPerDay": 2
                }
                """.formatted(futureDate);

        String createResp = mockMvc.perform(post("/api/v1/im/seva/custom")
                        .header("Authorization", "Bearer " + imToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(createBody))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.data.name").value("Festival Decoration"))
                .andReturn().getResponse().getContentAsString();

        String id = new com.fasterxml.jackson.databind.ObjectMapper()
                .readTree(createResp).path("data").path("id").asText();
        UUID.fromString(id);

        mockMvc.perform(patch("/api/v1/im/seva/custom/" + id)
                        .header("Authorization", "Bearer " + imToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"name\":\"Updated Decoration\",\"capacity\":4}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.name").value("Updated Decoration"))
                .andExpect(jsonPath("$.data.active").value(true));

        mockMvc.perform(delete("/api/v1/im/seva/custom/" + id)
                        .header("Authorization", "Bearer " + imToken))
                .andExpect(status().isNoContent());
    }

    @Test
    void adminDashboardHandlesUnpagedRequestsCleanly() throws Exception {
        mockMvc.perform(get("/api/v1/admin/dashboard")
                        .header("Authorization", "Bearer " + adminToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.data.totalPendingRequests").exists());
    }
}

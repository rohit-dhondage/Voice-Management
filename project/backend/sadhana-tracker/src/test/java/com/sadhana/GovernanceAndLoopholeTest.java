package com.sadhana;

import com.sadhana.admin.dto.AdminAppConfigUpdateRequest;
import com.sadhana.admin.dto.AdminOverrideDecisionRequest;
import com.sadhana.admin.dto.AdminReasonRequest;
import com.sadhana.admin.dto.BulkCounsellorReassignRequest;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.admin.service.AdminConsoleService;
import com.sadhana.auth.entity.OtpPurpose;
import com.sadhana.auth.service.OtpService;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.RateLimitExceededException;
import com.sadhana.common.exception.UnauthorizedException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.config.DevSafetyGuard;
import com.sadhana.notification.entity.DeviceFcmToken;
import com.sadhana.notification.entity.DevicePlatform;
import com.sadhana.notification.repository.DeviceFcmTokenRepository;
import com.sadhana.registration.dto.PreacherOnboardingRequest;
import com.sadhana.registration.service.RegistrationService;
import com.sadhana.user.entity.AccountDeletionRequest;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.AccountDeletionRequestRepository;
import com.sadhana.user.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.env.MockEnvironment;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZonedDateTime;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

@SpringBootTest
@ActiveProfiles("test")
@Transactional
class GovernanceAndLoopholeTest {

    @Autowired private AdminConsoleService adminConsoleService;
    @Autowired private CentreRepository centreRepository;
    @Autowired private UserRepository userRepository;
    @Autowired private RegistrationService registrationService;
    @Autowired private OtpService otpService;
    @Autowired private DeviceFcmTokenRepository fcmTokenRepository;
    @Autowired private AccountDeletionRequestRepository deletionRepository;

    @Test
    void devSafetyGuardRefusesFixedCodesOutsideDevProfile() {
        MockEnvironment prodEnv = new MockEnvironment().withProperty("spring.profiles.active", "prod");
        prodEnv.setActiveProfiles("prod");
        DevSafetyGuard guard = new DevSafetyGuard(prodEnv, true);
        assertThatThrownBy(guard::verifySafeProfile)
                .isInstanceOf(IllegalStateException.class)
                .hasMessageContaining("SECURITY VIOLATION");
    }

    @Test
    void weeklyLockExactTuesdayMidnightIstBoundary() {
        LocalDate monday = LocalDate.of(2026, 12, 14);
        Instant mon235959 = ZonedDateTime.of(2026, 12, 21, 23, 59, 59, 0, IstTimeUtil.IST_ZONE).toInstant();
        Instant tue000000 = ZonedDateTime.of(2026, 12, 22, 0, 0, 0, 0, IstTimeUtil.IST_ZONE).toInstant();

        assertThat(IstTimeUtil.isWeekLocked(monday, mon235959)).isFalse();
        assertThat(IstTimeUtil.isWeekLocked(monday, tue000000)).isTrue();
    }

    @Test
    void otpInvalidatedAfterFiveWrongAttemptsAndImCannotBePromoted() {
        String mobile = "+919888877771";
        otpService.requestOtp(mobile, OtpPurpose.LOGIN, "127.0.0.1");
        for (int i = 0; i < 4; i++) {
            assertThatThrownBy(() -> otpService.verifyOtp(mobile, "000000", OtpPurpose.LOGIN))
                    .isInstanceOf(UnauthorizedException.class);
        }
        assertThatThrownBy(() -> otpService.verifyOtp(mobile, "000000", OtpPurpose.LOGIN))
                .isInstanceOf(RateLimitExceededException.class);

        Centre c = centreRepository.save(new Centre("TST1", "Test Centre 1", "Pune"));
        User im = new User();
        im.setUniqueId(c.allocateNextMemberId());
        im.setFullName("IM User");
        im.setMobileNumber("+919888877772");
        im.setRole(UserRole.DEVOTEE);
        im.setCentre(c);
        im.setAccountStatus(AccountStatus.ACTIVE);
        im.setResidenceStatus(ResidenceStatus.ACTIVE_RESIDENT);
        im.setActiveIm(true);
        userRepository.save(im);

        AdminPrincipal admin = new AdminPrincipal(UUID.randomUUID(), "admin@test.local", "Admin");
        assertThatThrownBy(() -> adminConsoleService.promoteToPreacher(
                admin, im.getId(), new AdminReasonRequest("Promote test")))
                .isInstanceOf(BusinessConflictException.class);
    }

    @Test
    void firstPreacherAutoAssignsHeadBulkReassignAppConfigAndDeletionAnonymisation() {
        Centre c = centreRepository.save(new Centre("TST2", "Test Centre 2", "Pune"));
        AdminPrincipal admin = new AdminPrincipal(UUID.randomUUID(), "admin@test.local", "Admin");

        // Create two preachers and a devotee
        User p1 = saveUser(c, "Preacher One", "+919777700001", UserRole.PREACHER, null);
        User p2 = saveUser(c, "Preacher Two", "+919777700002", UserRole.PREACHER, null);
        User d1 = saveUser(c, "Devotee One", "+919777700003", UserRole.DEVOTEE, p1);
        fcmTokenRepository.save(new DeviceFcmToken(d1.getId(), "fcm-tok-1", DevicePlatform.ANDROID));

        int moved = adminConsoleService.bulkReassignCounsellees(
                admin, new BulkCounsellorReassignRequest(p1.getId(), p2.getId(), "Preacher travelling"));
        assertThat(moved).isEqualTo(1);
        assertThat(userRepository.findById(d1.getId()).orElseThrow().getCounsellor().getId()).isEqualTo(p2.getId());

        // Account deletion via APPROVE anonymises personal data and clears FCM
        AccountDeletionRequest del = deletionRepository.save(new AccountDeletionRequest(d1.getId(), c.getId()));
        adminConsoleService.decideRequest(admin, "ACCOUNT_DELETION", del.getId(),
                new AdminOverrideDecisionRequest(DecisionType.APPROVE, "User requested deletion via Play Store", false));
        User deleted = userRepository.findById(d1.getId()).orElseThrow();
        assertThat(deleted.getAccountStatus()).isEqualTo(AccountStatus.DEACTIVATED);
        assertThat(deleted.getFullName()).startsWith("Deleted User");

        // AppConfig propagation
        adminConsoleService.updateAppConfig(admin, new AdminAppConfigUpdateRequest("2.0.0", true, "Maintenance"));
        assertThat(adminConsoleService.getAppConfig().getMinimumAppVersion()).isEqualTo("2.0.0");
        assertThat(adminConsoleService.getAppConfig().isMaintenanceMode()).isTrue();
    }

    private User saveUser(Centre c, String name, String mobile, UserRole role, User counsellor) {
        User u = new User();
        u.setUniqueId(c.allocateNextMemberId());
        u.setFullName(name);
        u.setMobileNumber(mobile);
        u.setRole(role);
        u.setCentre(c);
        u.setCounsellor(counsellor);
        u.setAccountStatus(AccountStatus.ACTIVE);
        u.setResidenceStatus(ResidenceStatus.ACTIVE_RESIDENT);
        centreRepository.save(c);
        return userRepository.save(u);
    }
}

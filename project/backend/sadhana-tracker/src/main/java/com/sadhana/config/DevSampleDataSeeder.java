package com.sadhana.config;

import com.sadhana.admin.entity.AdminUser;
import com.sadhana.admin.repository.AdminUserRepository;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.group.repository.SadhanaGroupRepository;
import com.sadhana.im.entity.ImAppointment;
import com.sadhana.im.entity.ImAppointmentStatus;
import com.sadhana.im.repository.ImAppointmentRepository;
import com.sadhana.registration.entity.RegistrationRequest;
import com.sadhana.registration.entity.RegistrationStatus;
import com.sadhana.registration.entity.RegistrationType;
import com.sadhana.registration.repository.RegistrationRequestRepository;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import com.sadhana.seva.entity.SevaAssignment;
import com.sadhana.seva.entity.SevaAssignmentStatus;
import com.sadhana.seva.entity.SevaCatalogueItem;
import com.sadhana.seva.repository.SevaAssignmentRepository;
import com.sadhana.seva.repository.SevaCatalogueRepository;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Profile;
import org.springframework.core.annotation.Order;
import org.springframework.core.env.Environment;
import org.springframework.data.domain.Pageable;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;

/**
 * Dev-profile-only sample data seeder for local Flutter + Postman integration testing.
 * Never active in staging or production.
 */
@Slf4j
@Profile("dev")
@Order(2)
@Component
public class DevSampleDataSeeder implements ApplicationRunner {

    private final AdminUserRepository adminUserRepository;
    private final CentreRepository centreRepository;
    private final SadhanaGroupRepository groupRepository;
    private final UserRepository userRepository;
    private final RegistrationRequestRepository registrationRepository;
    private final ImAppointmentRepository imAppointmentRepository;
    private final SadhanaEntryRepository sadhanaEntryRepository;
    private final SevaCatalogueRepository sevaCatalogueRepository;
    private final SevaAssignmentRepository sevaAssignmentRepository;
    private final PasswordEncoder passwordEncoder;
    private final Environment environment;

    public DevSampleDataSeeder(
            AdminUserRepository adminUserRepository,
            CentreRepository centreRepository,
            SadhanaGroupRepository groupRepository,
            UserRepository userRepository,
            RegistrationRequestRepository registrationRepository,
            ImAppointmentRepository imAppointmentRepository,
            SadhanaEntryRepository sadhanaEntryRepository,
            SevaCatalogueRepository sevaCatalogueRepository,
            SevaAssignmentRepository sevaAssignmentRepository,
            PasswordEncoder passwordEncoder,
            Environment environment
    ) {
        this.adminUserRepository = adminUserRepository;
        this.centreRepository = centreRepository;
        this.groupRepository = groupRepository;
        this.userRepository = userRepository;
        this.registrationRepository = registrationRepository;
        this.imAppointmentRepository = imAppointmentRepository;
        this.sadhanaEntryRepository = sadhanaEntryRepository;
        this.sevaCatalogueRepository = sevaCatalogueRepository;
        this.sevaAssignmentRepository = sevaAssignmentRepository;
        this.passwordEncoder = passwordEncoder;
        this.environment = environment;
    }

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        if ("true".equalsIgnoreCase(environment.getProperty("dev.seed.reset"))) {
            sevaAssignmentRepository.deleteAll();
            sadhanaEntryRepository.deleteAll();
            imAppointmentRepository.deleteAll();
            registrationRepository.deleteAll();
            centreRepository.findAll().forEach(c -> c.setHeadPreacherId(null));
            userRepository.deleteAll();
            adminUserRepository.deleteAll();
            log.info("Dev seed reset complete; re-seeding sample data.");
        }
        seedAdmins();
        if (userRepository.count() > 0) {
            return;
        }
        Centre ggd = centreRepository.findByCodeIgnoreCase("GGD").orElseThrow();
        Centre nyc = centreRepository.findByCodeIgnoreCase("NYC").orElseThrow();

        SadhanaGroup nakula = groupRepository.findByCodeIgnoreCase("NAKULA").orElseThrow();
        SadhanaGroup arjuna = groupRepository.findByCodeIgnoreCase("ARJUNA").orElseThrow();
        SadhanaGroup bhima = groupRepository.findByCodeIgnoreCase("BHIMA").orElseThrow();
        SadhanaGroup yudhishtir = groupRepository.findByCodeIgnoreCase("YUDHISHTIR").orElseThrow();

        User ggdHead = createUser(ggd, null, null, "GGD Head Preacher", "+919000000001",
                UserRole.PREACHER, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE, false, null);
        ggd.setHeadPreacherId(ggdHead.getId());
        centreRepository.save(ggd);

        createUser(ggd, null, null, "GGD Second Preacher", "+919000000002",
                UserRole.PREACHER, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE, false, null);

        User nycHead = createUser(nyc, null, null, "NYC Head Preacher", "+919000000003",
                UserRole.PREACHER, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE, false, null);
        nyc.setHeadPreacherId(nycHead.getId());
        centreRepository.save(nyc);

        User dNakula = createUser(ggd, nakula, ggdHead, "Nakula Devotee", "+919000000011",
                UserRole.DEVOTEE, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE, false, null);
        User dArjunaIm = createUser(ggd, arjuna, ggdHead, "Arjuna IM Devotee", "+919000000012",
                UserRole.DEVOTEE, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE, true, null);
        createUser(ggd, bhima, ggdHead, "Bhima Devotee", "+919000000013",
                UserRole.DEVOTEE, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE, false, null);
        createUser(ggd, yudhishtir, ggdHead, "Yudhishtir Devotee", "+919000000014",
                UserRole.DEVOTEE, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.ACTIVE, false, null);

        createUser(ggd, nakula, ggdHead, "Non-Resident Devotee", "+919000000015",
                UserRole.DEVOTEE, ResidenceStatus.NON_RESIDENT, AccountStatus.ACTIVE, false, null);
        createUser(ggd, arjuna, ggdHead, "Temp Inactive Devotee", "+919000000016",
                UserRole.DEVOTEE, ResidenceStatus.TEMPORARILY_INACTIVE, AccountStatus.ACTIVE, false, null);

        User pendingUser = createUser(ggd, nakula, ggdHead, "Pending Applicant", "+919000000017",
                UserRole.DEVOTEE, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.PENDING_APPROVAL, false, null);
        createRegistration(pendingUser, ggd, RegistrationStatus.PENDING, null);

        User rejectedUser = createUser(ggd, nakula, ggdHead, "Rejected Applicant", "+919000000018",
                UserRole.DEVOTEE, ResidenceStatus.ACTIVE_RESIDENT, AccountStatus.REJECTED, false,
                "Please upload a clearer photo and select your counsellor.");
        createRegistration(rejectedUser, ggd, RegistrationStatus.REJECTED,
                "Please upload a clearer photo and select your counsellor.");

        ImAppointment imApp = new ImAppointment();
        imApp.setCentreId(ggd.getId());
        imApp.setDevoteeId(dArjunaIm.getId());
        imApp.setDevoteeName(dArjunaIm.getFullName());
        imApp.setStatus(ImAppointmentStatus.ACTIVE);
        imApp.setStartedAt(Instant.now());
        imApp.setAppointedById(ggdHead.getId());
        imAppointmentRepository.save(imApp);

        seedSampleSadhanaAndSeva(ggd, dNakula);
        log.info("Seeded dev sample data (test OTP=123456; admin1@sadhana.local / Admin@1234)");
    }

    private void seedAdmins() {
        if (adminUserRepository.count() > 0) return;
        for (String email : List.of("admin1@sadhana.local", "admin2@sadhana.local")) {
            AdminUser a = new AdminUser();
            a.setEmail(email);
            a.setFullName(email.startsWith("admin1") ? "Primary Developer" : "Backup Developer");
            a.setPasswordHash(passwordEncoder.encode("Admin@1234"));
            a.setTotpSecret("JBSWY3DPEHPK3PXP");
            a.setActive(true);
            adminUserRepository.save(a);
        }
    }

    private User createUser(
            Centre centre, SadhanaGroup group, User counsellor, String fullName, String mobile,
            UserRole role, ResidenceStatus resStatus, AccountStatus accStatus,
            boolean activeIm, String rejectionReason) {
        User u = new User();
        u.setUniqueId(centre.allocateNextMemberId());
        u.setFullName(fullName);
        u.setMobileNumber(mobile);
        u.setRole(role);
        u.setCentre(centre);
        u.setGroup(group);
        u.setCounsellor(counsellor);
        u.setResidenceStatus(resStatus);
        u.setAccountStatus(accStatus);
        u.setActiveIm(activeIm);
        u.setRejectionReason(rejectionReason);
        centreRepository.save(centre);
        return userRepository.save(u);
    }

    private void createRegistration(User user, Centre centre, RegistrationStatus status, String reason) {
        RegistrationRequest req = new RegistrationRequest();
        req.setUser(user);
        req.setCentre(centre);
        req.setRegistrationType(RegistrationType.DEVOTEE);
        req.setStatus(status);
        req.setRejectionReason(reason);
        req.setSubmittedAt(Instant.now());
        if (status != RegistrationStatus.PENDING) {
            req.setReviewedAt(Instant.now());
            req.setReviewedByType("PREACHER");
        }
        registrationRepository.save(req);
    }

    private void seedSampleSadhanaAndSeva(Centre ggd, User devotee) {
        LocalDate today = IstTimeUtil.todayIst();
        LocalDate lastWeekMon = IstTimeUtil.weekStartMonday(today).minusWeeks(1);
        LocalDate thisWeekMon = IstTimeUtil.weekStartMonday(today);

        SadhanaEntry lockedEntry = new SadhanaEntry();
        lockedEntry.setUserId(devotee.getId());
        lockedEntry.setCentreId(ggd.getId());
        lockedEntry.setGroupCode("NAKULA");
        lockedEntry.setEntryDate(lastWeekMon);
        lockedEntry.setWeekStartDate(lastWeekMon);
        lockedEntry.setSubmittedAt(Instant.now().minusSeconds(7L * 86400));
        lockedEntry.setCardFillingMarks(5.0);
        lockedEntry.setCalculatedScore(120.0);
        lockedEntry.setLocked(true);
        lockedEntry.setLockedAt(IstTimeUtil.weeklyLockDeadlineUtc(lastWeekMon));

        SadhanaEntry openEntry = new SadhanaEntry();
        openEntry.setUserId(devotee.getId());
        openEntry.setCentreId(ggd.getId());
        openEntry.setGroupCode("NAKULA");
        openEntry.setEntryDate(thisWeekMon);
        openEntry.setWeekStartDate(thisWeekMon);
        openEntry.setSubmittedAt(Instant.now());
        openEntry.setCardFillingMarks(5.0);
        openEntry.setCalculatedScore(110.0);
        openEntry.setLocked(false);

        sadhanaEntryRepository.saveAll(List.of(lockedEntry, openEntry));

        List<SevaCatalogueItem> sevas = sevaCatalogueRepository
                .findByCentreIdAndActiveTrueOrderByNameAsc(ggd.getId(), Pageable.unpaged())
                .getContent();
        if (!sevas.isEmpty()) {
            SevaCatalogueItem s = sevas.get(0);
            SevaAssignment a = new SevaAssignment();
            a.setCentreId(ggd.getId());
            a.setDevoteeId(devotee.getId());
            a.setDevoteeName(devotee.getFullName());
            a.setSevaId(s.getId());
            a.setSevaName(s.getName());
            a.setAssignmentDate(today.plusDays(1));
            a.setStatus(SevaAssignmentStatus.ASSIGNED);
            sevaAssignmentRepository.save(a);
        }
    }
}

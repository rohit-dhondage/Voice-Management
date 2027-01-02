package com.sadhana.morningprogram.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.dto.DecisionType;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.morningprogram.dto.MpDtos.*;
import com.sadhana.morningprogram.entity.*;
import com.sadhana.morningprogram.repository.*;
import com.sadhana.notification.service.NotificationService;
import com.sadhana.sadhana.entity.SadhanaEntry;
import com.sadhana.sadhana.entity.SadhanaEntryActivity;
import com.sadhana.sadhana.repository.SadhanaEntryRepository;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class MorningProgramService {

    private final MpActivityRepository activityRepo;
    private final MpAppointmentRepository appointmentRepo;
    private final MpHandoverRepository handoverRepo;
    private final MpAttendanceRecordRepository recordRepo;
    private final MpNotificationLogRepository notificationLogRepo;
    private final SadhanaEntryRepository sadhanaEntryRepo;
    private final UserRepository userRepo;
    private final NotificationService notificationService;
    private final MpNotificationEngine notificationEngine;

    public MorningProgramService(
            MpActivityRepository activityRepo,
            MpAppointmentRepository appointmentRepo,
            MpHandoverRepository handoverRepo,
            MpAttendanceRecordRepository recordRepo,
            MpNotificationLogRepository notificationLogRepo,
            SadhanaEntryRepository sadhanaEntryRepo,
            UserRepository userRepo,
            NotificationService notificationService,
            MpNotificationEngine notificationEngine
    ) {
        this.activityRepo = activityRepo;
        this.appointmentRepo = appointmentRepo;
        this.handoverRepo = handoverRepo;
        this.recordRepo = recordRepo;
        this.notificationLogRepo = notificationLogRepo;
        this.sadhanaEntryRepo = sadhanaEntryRepo;
        this.userRepo = userRepo;
        this.notificationService = notificationService;
        this.notificationEngine = notificationEngine;
    }

    private User requireUser(UUID userId) {
        return userRepo.findWithDetailsById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User", userId));
    }

    private void ensureSameCentrePreacher(User actor, UUID centreId) {
        if (actor.getRole() != UserRole.PREACHER || !actor.getCentre().getId().equals(centreId)) {
            throw new ForbiddenOperationException("FORBIDDEN", "Only authorised preachers of this centre can perform this action");
        }
    }

    private void ensureActiveMpIncharge(User actor) {
        UUID centreId = actor.getCentre().getId();
        boolean isAppointed = appointmentRepo.existsByDevoteeIdAndStatus(actor.getId(), MpAppointmentStatus.ACTIVE);
        boolean isDelegate = handoverRepo.existsByToDevoteeIdAndStatus(actor.getId(), MpHandoverStatus.ACTIVE);
        if (!isAppointed && !isDelegate) {
            throw new ForbiddenOperationException("FORBIDDEN", "Only the active Morning Program Incharge or temporary delegate can access this");
        }
        if (actor.getRole() != UserRole.DEVOTEE || actor.getResidenceStatus() != ResidenceStatus.ACTIVE_RESIDENT) {
            throw new ForbiddenOperationException("FORBIDDEN", "Only active resident devotees in centre " + centreId + " may record attendance");
        }
    }

    private void ensureNoActiveDesignation(User devotee) {
        if (devotee.isActiveIm()
                || appointmentRepo.existsByDevoteeIdAndStatus(devotee.getId(), MpAppointmentStatus.ACTIVE)
                || handoverRepo.existsByToDevoteeIdAndStatus(devotee.getId(), MpHandoverStatus.ACTIVE)) {
            throw new BusinessConflictException(
                    "DESIGNATION_CONFLICT",
                    "This devotee already holds an active centre designation. Only one designation is allowed at a time."
            );
        }
    }

    @Transactional
    public List<MpActivity> ensureDefaultActivities(UUID centreId) {
        List<MpActivity> existing = activityRepo.findByCentreIdOrderByDisplayOrderAsc(centreId);
        if (!existing.isEmpty()) {
            boolean hasSa = existing.stream()
                    .anyMatch(a -> "SHIKSHA_ASHTAKAM".equalsIgnoreCase(a.getCode()));
            if (!hasSa) {
                for (MpActivity a : existing) {
                    switch (a.getCode().toUpperCase()) {
                        case "MANGAL_ARTI" -> a.setDisplayOrder(2);
                        case "NARASIMHA_ARTI" -> a.setDisplayOrder(3);
                        case "TULSI_ARTI" -> a.setDisplayOrder(4);
                        case "MORNING_CLASS" -> a.setDisplayOrder(5);
                        default -> { }
                    }
                    activityRepo.save(a);
                }
                activityRepo.save(buildActivity(
                        centreId, "SHIKSHA_ASHTAKAM", "Shiksha Ashtakam", "SHIKSHASHTAKAM_REPORTING", 1));
                return activityRepo.findByCentreIdOrderByDisplayOrderAsc(centreId);
            }
            return existing;
        }

        List<MpActivity> defaults = List.of(
                buildActivity(centreId, "SHIKSHA_ASHTAKAM", "Shiksha Ashtakam", "SHIKSHASHTAKAM_REPORTING", 1),
                buildActivity(centreId, "MANGAL_ARTI", "Mangal Arati", "MANGAL_ARTI_NA_TA", 2),
                buildActivity(centreId, "NARASIMHA_ARTI", "Narasimha Arati", null, 3),
                buildActivity(centreId, "TULSI_ARTI", "Tulsi Arati", null, 4),
                buildActivity(centreId, "MORNING_CLASS", "Morning Class", "MORNING_CLASS", 5)
        );
        return activityRepo.saveAll(defaults);
    }

    private MpActivity buildActivity(UUID centreId, String code, String name, String crossCheck, int order) {
        MpActivity a = new MpActivity();
        a.setCentreId(centreId);
        a.setCode(code);
        a.setName(name);
        a.setSadhanaCrossCheckCode(crossCheck);
        a.setDisplayOrder(order);
        a.setActive(true);
        return a;
    }

    // ── Activities config ────────────────────────────────────────────────────

    @Transactional
    public List<MpActivityDto> listActivities(AuthenticatedUser currentUser, UUID centreId, boolean includeInactive) {
        User actor = requireUser(currentUser.userId());
        if (!actor.getCentre().getId().equals(centreId)) {
            throw new ForbiddenOperationException("FORBIDDEN", "Cannot access another centre's Morning Program activities");
        }
        ensureDefaultActivities(centreId);
        List<MpActivity> list = includeInactive
                ? activityRepo.findByCentreIdOrderByDisplayOrderAsc(centreId)
                : activityRepo.findByCentreIdAndActiveTrueOrderByDisplayOrderAsc(centreId);
        return list.stream().map(this::toActivityDto).toList();
    }

    @Transactional
    public MpActivityDto addActivity(AuthenticatedUser currentUser, UUID centreId, MpActivityUpsertRequest req) {
        User actor = requireUser(currentUser.userId());
        ensureSameCentrePreacher(actor, centreId);
        String code = req.code().trim().toUpperCase().replace(' ', '_');
        if (activityRepo.existsByCentreIdAndCodeIgnoreCase(centreId, code)) {
            throw new BusinessConflictException("DUPLICATE_ACTIVITY", "Activity code already exists for this centre");
        }
        MpActivity a = new MpActivity();
        a.setCentreId(centreId);
        a.setCode(code);
        a.setName(req.name().trim());
        a.setSadhanaCrossCheckCode(req.sadhanaCrossCheckCode());
        a.setDisplayOrder(req.displayOrder() != null ? req.displayOrder() : 10);
        a.setActive(true);
        return toActivityDto(activityRepo.save(a));
    }

    @Transactional
    public MpActivityDto patchActivity(
            AuthenticatedUser currentUser,
            UUID centreId,
            UUID activityId,
            MpActivityPatchRequest req
    ) {
        User actor = requireUser(currentUser.userId());
        ensureSameCentrePreacher(actor, centreId);
        MpActivity a = activityRepo.findByIdAndCentreId(activityId, centreId)
                .orElseThrow(() -> new ResourceNotFoundException("Morning Program activity", activityId));
        if (req.name() != null && !req.name().isBlank()) a.setName(req.name().trim());
        if (req.sadhanaCrossCheckCode() != null) a.setSadhanaCrossCheckCode(req.sadhanaCrossCheckCode());
        if (req.displayOrder() != null) a.setDisplayOrder(req.displayOrder());
        if (req.active() != null) a.setActive(req.active());
        return toActivityDto(activityRepo.save(a));
    }

    // ── Appointments ─────────────────────────────────────────────────────────

    @Transactional(readOnly = true)
    public MpCurrentAppointmentsDto getCurrentAppointments(AuthenticatedUser currentUser, UUID centreIdParam) {
        User actor = requireUser(currentUser.userId());
        UUID centreId = centreIdParam != null ? centreIdParam : actor.getCentre().getId();
        if (!actor.getCentre().getId().equals(centreId)) {
            throw new ForbiddenOperationException("FORBIDDEN", "Cannot view another centre's MP Incharge appointments");
        }
        MpAppointmentDto main = appointmentRepo
                .findByCentreIdAndAppointmentTypeAndStatus(centreId, MpAppointmentType.MAIN, MpAppointmentStatus.ACTIVE)
                .map(this::toAppointmentDto).orElse(null);
        MpAppointmentDto backup = appointmentRepo
                .findByCentreIdAndAppointmentTypeAndStatus(centreId, MpAppointmentType.BACKUP, MpAppointmentStatus.ACTIVE)
                .map(this::toAppointmentDto).orElse(null);
        MpHandoverDto activeHandover = handoverRepo
                .findFirstByCentreIdAndStatusOrderByCreatedAtDesc(centreId, MpHandoverStatus.ACTIVE)
                .map(this::toHandoverDto).orElse(null);
        return new MpCurrentAppointmentsDto(main, backup, activeHandover);
    }

    @Transactional(readOnly = true)
    public Page<MpAppointmentDto> getAppointmentHistory(
            AuthenticatedUser currentUser,
            UUID centreIdParam,
            Pageable pageable
    ) {
        User actor = requireUser(currentUser.userId());
        UUID centreId = centreIdParam != null ? centreIdParam : actor.getCentre().getId();
        if (!actor.getCentre().getId().equals(centreId)) {
            throw new ForbiddenOperationException("FORBIDDEN", "Cannot view another centre's appointment history");
        }
        return appointmentRepo.findByCentreIdOrderByStartedAtDesc(centreId, pageable)
                .map(this::toAppointmentDto);
    }

    @Transactional
    public MpAppointmentDto appoint(AuthenticatedUser currentUser, MpAppointmentCreateRequest req) {
        User preacher = requireUser(currentUser.userId());
        UUID centreId = preacher.getCentre().getId();
        ensureSameCentrePreacher(preacher, centreId);

        if (req.appointmentType() != MpAppointmentType.MAIN && req.appointmentType() != MpAppointmentType.BACKUP) {
            throw new BadRequestException("VALIDATION_ERROR", "Only MAIN or BACKUP can be appointed directly");
        }

        User target = requireUser(req.devoteeId());
        if (!target.getCentre().getId().equals(centreId)
                || target.getRole() != UserRole.DEVOTEE
                || target.getAccountStatus() != AccountStatus.ACTIVE
                || target.getResidenceStatus() != ResidenceStatus.ACTIVE_RESIDENT) {
            throw new BadRequestException("VALIDATION_ERROR", "Target must be an ACTIVE_RESIDENT devotee of the same centre");
        }

        ensureNoActiveDesignation(target);

        boolean slotTaken = appointmentRepo
                .findByCentreIdAndAppointmentTypeAndStatus(centreId, req.appointmentType(), MpAppointmentStatus.ACTIVE)
                .isPresent();
        if (slotTaken) {
            throw new BusinessConflictException("SLOT_OCCUPIED", "Terminate the existing " + req.appointmentType() + " MP Incharge first");
        }

        MpAppointment appt = new MpAppointment();
        appt.setCentreId(centreId);
        appt.setDevoteeId(target.getId());
        appt.setDevoteeName(target.getFullName());
        appt.setDevoteeUniqueId(target.getUniqueId());
        appt.setAppointmentType(req.appointmentType());
        appt.setStatus(MpAppointmentStatus.ACTIVE);
        appt.setAppointedById(preacher.getId());
        appt.setAppointedByName(preacher.getFullName());
        appt.setStartedAt(Instant.now());
        return toAppointmentDto(appointmentRepo.save(appt));
    }

    @Transactional
    public MpAppointmentDto terminate(AuthenticatedUser currentUser, UUID appointmentId, MpAppointmentTerminateRequest req) {
        User preacher = requireUser(currentUser.userId());
        MpAppointment appt = appointmentRepo.findById(appointmentId)
                .orElseThrow(() -> new ResourceNotFoundException("MP Incharge appointment", appointmentId));
        ensureSameCentrePreacher(preacher, appt.getCentreId());
        if (appt.getStatus() != MpAppointmentStatus.ACTIVE) {
            throw new BusinessConflictException("INVALID_STATE", "Appointment is already ended");
        }
        appt.setStatus(MpAppointmentStatus.TERMINATED);
        appt.setEndedAt(Instant.now());
        appt.setEndReason(req.reason().trim());
        return toAppointmentDto(appointmentRepo.save(appt));
    }

    @Transactional
    public MpAppointmentDto resign(AuthenticatedUser currentUser) {
        User actor = requireUser(currentUser.userId());
        MpAppointment appt = appointmentRepo.findByDevoteeIdAndStatus(actor.getId(), MpAppointmentStatus.ACTIVE)
                .orElseThrow(() -> new BusinessConflictException("NO_ACTIVE_APPOINTMENT", "You do not hold an active MP Incharge appointment"));
        appt.setStatus(MpAppointmentStatus.RESIGNED);
        appt.setEndedAt(Instant.now());
        appt.setEndReason("Resigned by devotee");
        return toAppointmentDto(appointmentRepo.save(appt));
    }

    // ── Temporary Handover ───────────────────────────────────────────────────

    @Transactional(readOnly = true)
    public List<MpHandoverDto> listHandovers(AuthenticatedUser currentUser) {
        User actor = requireUser(currentUser.userId());
        return handoverRepo.findByCentreIdOrderByCreatedAtDesc(actor.getCentre().getId())
                .stream().map(this::toHandoverDto).toList();
    }

    @Transactional
    public MpHandoverDto createHandover(AuthenticatedUser currentUser, MpHandoverCreateRequest req) {
        User actor = requireUser(currentUser.userId());
        ensureActiveMpIncharge(actor);

        User target = requireUser(req.toDevoteeId());
        if (!target.getCentre().getId().equals(actor.getCentre().getId())
                || target.getRole() != UserRole.DEVOTEE
                || target.getAccountStatus() != AccountStatus.ACTIVE
                || target.getResidenceStatus() != ResidenceStatus.ACTIVE_RESIDENT) {
            throw new BadRequestException("VALIDATION_ERROR", "Target must be an ACTIVE_RESIDENT devotee of the same centre");
        }
        ensureNoActiveDesignation(target);

        MpHandover h = new MpHandover();
        h.setCentreId(actor.getCentre().getId());
        h.setFromDevoteeId(actor.getId());
        h.setFromDevoteeName(actor.getFullName());
        h.setToDevoteeId(target.getId());
        h.setToDevoteeName(target.getFullName());
        h.setStatus(MpHandoverStatus.PENDING);
        h.setNote(req.note());
        MpHandover saved = handoverRepo.save(h);

        notificationService.notifyUser(
                target.getId(),
                "Temporary Morning Program Handover",
                actor.getFullName() + " requested you to temporarily record Morning Program attendance.",
                "MP_HANDOVER_REQUEST",
                false
        );
        return toHandoverDto(saved);
    }

    @Transactional
    public MpHandoverDto decideHandover(AuthenticatedUser currentUser, UUID handoverId, DecisionRequest req) {
        User actor = requireUser(currentUser.userId());
        MpHandover h = handoverRepo.findById(handoverId)
                .orElseThrow(() -> new ResourceNotFoundException("Handover request", handoverId));
        if (!h.getToDevoteeId().equals(actor.getId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "Only the target devotee can accept or reject this handover");
        }
        if (h.getStatus() != MpHandoverStatus.PENDING) {
            throw new BusinessConflictException("INVALID_STATE", "Handover request is no longer pending");
        }
        if (req.decision() == DecisionType.REJECT) {
            if (req.reason() == null || req.reason().isBlank()) {
                throw new BadRequestException("VALIDATION_ERROR", "Rejection reason is mandatory");
            }
            h.setStatus(MpHandoverStatus.REJECTED);
            h.setRejectionReason(req.reason().trim());
        } else {
            ensureNoActiveDesignation(actor);
            h.setStatus(MpHandoverStatus.ACTIVE);
        }
        h.setDecidedAt(Instant.now());
        return toHandoverDto(handoverRepo.save(h));
    }

    @Transactional
    public MpHandoverDto reclaimHandover(AuthenticatedUser currentUser, UUID handoverId) {
        User actor = requireUser(currentUser.userId());
        MpHandover h = handoverRepo.findById(handoverId)
                .orElseThrow(() -> new ResourceNotFoundException("Handover request", handoverId));
        if (!h.getFromDevoteeId().equals(actor.getId())) {
            throw new ForbiddenOperationException("FORBIDDEN", "Only the original MP Incharge can reclaim this handover");
        }
        if (h.getStatus() != MpHandoverStatus.ACTIVE) {
            throw new BusinessConflictException("INVALID_STATE", "Only an active handover can be reclaimed");
        }
        h.setStatus(MpHandoverStatus.RECLAIMED);
        h.setReclaimedAt(Instant.now());
        MpHandover saved = handoverRepo.save(h);

        notificationService.notifyUser(
                h.getToDevoteeId(),
                "Morning Program Seva Reclaimed",
                actor.getFullName() + " has resumed recording Morning Program attendance.",
                "MP_HANDOVER_RECLAIMED",
                false
        );
        return toHandoverDto(saved);
    }

    // ── Daily Attendance Sheet & Bulk Save ───────────────────────────────────

    @Transactional
    public MpAttendanceSheetDto getAttendanceSheet(
            AuthenticatedUser currentUser,
            LocalDate date,
            UUID groupId,
            String statusFilter
    ) {
        User actor = requireUser(currentUser.userId());
        ensureActiveMpIncharge(actor);
        return buildSheet(actor, date, groupId, statusFilter);
    }

    @Transactional
    public MpAttendanceSheetDto saveAttendanceBulk(AuthenticatedUser currentUser, MpAttendanceBulkRequest req) {
        User actor = requireUser(currentUser.userId());
        ensureActiveMpIncharge(actor);

        LocalDate today = IstTimeUtil.todayIst();
        if (req.date().isAfter(today)) {
            throw new BadRequestException("FUTURE_DATE_NOT_ALLOWED", "Morning Program attendance cannot be recorded for future dates.");
        }
        if (IstTimeUtil.isWeekLocked(req.date(), Instant.now())) {
            throw new BusinessConflictException("WEEK_PERMANENTLY_LOCKED", "This week locked permanently on Tuesday 00:00:00 IST and is read-only.");
        }

        UUID centreId = actor.getCentre().getId();
        List<MpActivity> activeActs = ensureDefaultActivities(centreId).stream()
                .filter(MpActivity::isActive).toList();
        Map<UUID, MpActivity> actById = activeActs.stream()
                .collect(Collectors.toMap(MpActivity::getId, a -> a));

        Set<UUID> touchedDevotees = new HashSet<>();
        for (MpAttendanceBulkItem item : req.entries()) {
            User devotee = requireUser(item.devoteeId());
            if (!devotee.getCentre().getId().equals(centreId)
                    || devotee.getRole() != UserRole.DEVOTEE
                    || devotee.getAccountStatus() != AccountStatus.ACTIVE
                    || devotee.getResidenceStatus() != ResidenceStatus.ACTIVE_RESIDENT) {
                throw new BadRequestException("VALIDATION_ERROR", "Attendance can only be marked for ACTIVE_RESIDENT devotees of this centre");
            }
            if (!actById.containsKey(item.activityId())) {
                throw new ResourceNotFoundException("Morning Program activity", item.activityId());
            }
            MpAttendanceRecord rec = recordRepo
                    .findByCentreIdAndDevoteeIdAndActivityIdAndAttendanceDate(
                            centreId, item.devoteeId(), item.activityId(), req.date())
                    .orElseGet(() -> {
                        MpAttendanceRecord r = new MpAttendanceRecord();
                        r.setCentreId(centreId);
                        r.setDevoteeId(item.devoteeId());
                        r.setActivityId(item.activityId());
                        r.setAttendanceDate(req.date());
                        r.setOnBreakSnapshot(devotee.isOnBreak());
                        return r;
                    });
            if (rec.isOnBreakSnapshot()) {
                throw new BusinessConflictException(
                        "DEVOTEE_ON_BREAK_LOCKED",
                        "This devotee is on break for this date; attendance is locked as ON_BREAK."
                );
            }
            rec.setStatus(item.status());
            rec.setReason(item.status() == MpAttendanceStatus.PRESENT ? null : item.reason());
            rec.setCustomNote(item.status() == MpAttendanceStatus.PRESENT ? null : item.customNote());
            rec.setMarkedById(actor.getId());
            recordRepo.save(rec);
            touchedDevotees.add(item.devoteeId());
        }

        boolean shouldNotify = req.sendNotifications() == null || req.sendNotifications();
        if (shouldNotify) {
            dispatchCombinedNotifications(centreId, req.date(), activeActs, touchedDevotees);
        }

        return buildSheet(actor, req.date(), null, "ALL");
    }

    private void dispatchCombinedNotifications(
            UUID centreId,
            LocalDate date,
            List<MpActivity> activeActs,
            Set<UUID> touchedDevotees
    ) {
        for (UUID devoteeId : touchedDevotees) {
            if (notificationLogRepo.existsByDevoteeIdAndAttendanceDate(devoteeId, date)) {
                continue; // Suppress duplicate/edit pushes
            }
            User devotee = userRepo.findById(devoteeId).orElse(null);
            if (devotee == null) continue;

            List<MpAttendanceRecord> dayRecords =
                    recordRepo.findByDevoteeIdAndAttendanceDateBetweenOrderByAttendanceDateDesc(devoteeId, date, date);
            Map<UUID, MpAttendanceRecord> byAct = dayRecords.stream()
                    .collect(Collectors.toMap(MpAttendanceRecord::getActivityId, r -> r, (a, b) -> b));

            List<MpActivityEntryDto> entries = activeActs.stream().map(act -> {
                MpAttendanceRecord r = byAct.get(act.getId());
                return new MpActivityEntryDto(
                        act.getId(),
                        act.getCode(),
                        act.getName(),
                        r != null ? r.getStatus() : MpAttendanceStatus.UNMARKED,
                        r != null ? r.getReason() : null,
                        r != null ? r.getCustomNote() : null,
                        r != null ? r.getUpdatedAt() : null
                );
            }).toList();

            var prevLog = notificationLogRepo
                    .findFirstByDevoteeIdAndCategoryOrderByCreatedAtDesc(
                            devoteeId, notificationEngine.classify(entries).name())
                    .orElse(null);

            var msg = notificationEngine.buildForSubmission(
                    devotee.getFullName(),
                    date,
                    entries,
                    prevLog != null ? prevLog.getTemplateIndex() : null
            );
            if (msg == null) continue;

            MpNotificationLog log = new MpNotificationLog();
            log.setDevoteeId(devoteeId);
            log.setAttendanceDate(date);
            log.setCategory(msg.category().name());
            log.setTemplateIndex(msg.templateIndex());
            log.setSignature(msg.signature());
            notificationLogRepo.save(log);

            notificationService.notifyUser(
                    devoteeId,
                    msg.title(),
                    msg.fullBody(),
                    "MORNING_PROGRAM_ATTENDANCE",
                    false
            );
        }
    }

    private MpAttendanceSheetDto buildSheet(User actor, LocalDate date, UUID groupId, String statusFilter) {
        UUID centreId = actor.getCentre().getId();
        List<MpActivity> activeActs = ensureDefaultActivities(centreId).stream()
                .filter(MpActivity::isActive)
                .sorted(Comparator.comparingInt(MpActivity::getDisplayOrder))
                .toList();

        List<User> residents = userRepo.findByCentreIdAndRoleAndAccountStatusAndResidenceStatus(
                centreId, UserRole.DEVOTEE, AccountStatus.ACTIVE, ResidenceStatus.ACTIVE_RESIDENT);

        List<MpAttendanceRecord> dayRecords = recordRepo.findByCentreIdAndAttendanceDate(centreId, date);
        Map<UUID, Map<UUID, MpAttendanceRecord>> byDevotee = new HashMap<>();
        for (MpAttendanceRecord r : dayRecords) {
            byDevotee.computeIfAbsent(r.getDevoteeId(), k -> new HashMap<>()).put(r.getActivityId(), r);
        }

        List<MpDevoteeDayRowDto> allRows = new ArrayList<>();
        int markedResidents = 0, onBreakCount = 0, presentDevotees = 0, lateDevotees = 0, absentDevotees = 0, unmarkedDevotees = 0;

        for (User dev : residents) {
            if (groupId != null && (dev.getGroup() == null || !dev.getGroup().getId().equals(groupId))) {
                continue;
            }
            Map<UUID, MpAttendanceRecord> devMap = byDevotee.getOrDefault(dev.getId(), Map.of());
            boolean onBreakSnapshot = !devMap.isEmpty()
                    ? devMap.values().stream().anyMatch(MpAttendanceRecord::isOnBreakSnapshot)
                    : dev.isOnBreak();

            List<MpActivityEntryDto> entries = activeActs.stream().map(act -> {
                if (onBreakSnapshot) {
                    return new MpActivityEntryDto(act.getId(), act.getCode(), act.getName(),
                            MpAttendanceStatus.ON_BREAK, null, null, null);
                }
                MpAttendanceRecord r = devMap.get(act.getId());
                return new MpActivityEntryDto(
                        act.getId(),
                        act.getCode(),
                        act.getName(),
                        r != null ? r.getStatus() : MpAttendanceStatus.UNMARKED,
                        r != null ? r.getReason() : null,
                        r != null ? r.getCustomNote() : null,
                        r != null ? r.getUpdatedAt() : null
                );
            }).toList();

            if (onBreakSnapshot) {
                onBreakCount++;
            } else {
                boolean hasUnmarked = entries.stream().anyMatch(e -> e.status() == MpAttendanceStatus.UNMARKED);
                if (hasUnmarked) unmarkedDevotees++;
                else markedResidents++;
                if (entries.stream().anyMatch(e -> e.status() == MpAttendanceStatus.PRESENT)) presentDevotees++;
                if (entries.stream().anyMatch(e -> e.status() == MpAttendanceStatus.LATE)) lateDevotees++;
                if (entries.stream().anyMatch(e -> e.status() == MpAttendanceStatus.ABSENT)) absentDevotees++;
            }

            allRows.add(new MpDevoteeDayRowDto(
                    dev.getId(),
                    dev.getFullName(),
                    dev.getUniqueId(),
                    dev.getGroup() != null ? dev.getGroup().getId() : null,
                    dev.getGroup() != null ? dev.getGroup().getName() : "Unassigned",
                    onBreakSnapshot,
                    dev.getId().equals(actor.getId()),
                    entries
            ));
        }

        MpDailySummaryDto summary = new MpDailySummaryDto(
                allRows.size(), markedResidents, onBreakCount,
                presentDevotees, lateDevotees, absentDevotees, unmarkedDevotees
        );
        Instant lockUtc = IstTimeUtil.weeklyLockDeadlineUtc(IstTimeUtil.weekStartMonday(date));
        boolean locked = IstTimeUtil.isWeekLocked(date, Instant.now());

        return new MpAttendanceSheetDto(
                date, locked, lockUtc,
                activeActs.stream().map(this::toActivityDto).toList(),
                summary,
                allRows
        );
    }

    // ── Insights & Self-view & Preacher View ─────────────────────────────────

    @Transactional(readOnly = true)
    public MpInsightsDto getInsights(AuthenticatedUser currentUser, LocalDate startDate, LocalDate endDate, UUID groupId) {
        User actor = requireUser(currentUser.userId());
        ensureActiveMpIncharge(actor);
        UUID centreId = actor.getCentre().getId();

        List<User> residents = userRepo.findByCentreIdAndRoleAndAccountStatusAndResidenceStatus(
                centreId, UserRole.DEVOTEE, AccountStatus.ACTIVE, ResidenceStatus.ACTIVE_RESIDENT);
        List<MpAttendanceRecord> records = recordRepo.findByCentreIdAndAttendanceDateBetween(centreId, startDate, endDate);
        Map<UUID, List<MpAttendanceRecord>> byDev = records.stream()
                .collect(Collectors.groupingBy(MpAttendanceRecord::getDevoteeId));

        Map<String, Integer> reasonCounts = new HashMap<>();
        List<MpDevoteeInsightItem> items = new ArrayList<>();
        List<MpConsecutiveAbsenceAlert> alerts = new ArrayList<>();
        int totalPos = 0, totalDenom = 0;

        for (User dev : residents) {
            if (groupId != null && (dev.getGroup() == null || !dev.getGroup().getId().equals(groupId))) continue;
            List<MpAttendanceRecord> list = byDev.getOrDefault(dev.getId(), List.of());
            int p = 0, l = 0, a = 0;
            Set<LocalDate> breakDays = new HashSet<>();
            Set<LocalDate> activeDays = new HashSet<>();
            for (MpAttendanceRecord r : list) {
                if (r.isOnBreakSnapshot()) {
                    breakDays.add(r.getAttendanceDate());
                    continue;
                }
                activeDays.add(r.getAttendanceDate());
                if (r.getStatus() == MpAttendanceStatus.PRESENT) p++;
                else if (r.getStatus() == MpAttendanceStatus.LATE) l++;
                else if (r.getStatus() == MpAttendanceStatus.ABSENT) a++;
                if (r.getReason() != null) {
                    reasonCounts.merge(r.getReason().getLabel(), 1, Integer::sum);
                }
            }
            int denom = p + l + a;
            double pct = denom == 0 ? 0.0 : Math.round(((p + l * 0.5) / denom) * 1000.0) / 10.0;
            totalPos += p + l;
            totalDenom += denom;

            items.add(new MpDevoteeInsightItem(
                    dev.getId(), dev.getFullName(), dev.getUniqueId(),
                    dev.getGroup() != null ? dev.getGroup().getName() : "Unassigned",
                    pct, activeDays.size(), breakDays.size(), p, l, a
            ));
        }

        double overall = totalDenom == 0 ? 0.0 : Math.round((totalPos / (double) totalDenom) * 1000.0) / 10.0;
        List<MpReasonBreakdownItem> breakdown = reasonCounts.entrySet().stream()
                .map(e -> new MpReasonBreakdownItem(e.getKey(), e.getValue()))
                .sorted(Comparator.comparingInt(MpReasonBreakdownItem::count).reversed())
                .toList();

        return new MpInsightsDto(startDate, endDate, overall, items, alerts, breakdown);
    }

    @Transactional
    public MpDevoteeHistoryDto getMyHistory(AuthenticatedUser currentUser, LocalDate start, LocalDate end) {
        User dev = requireUser(currentUser.userId());
        LocalDate endDate = end != null ? end : IstTimeUtil.todayIst();
        LocalDate startDate = start != null ? start : endDate.minusDays(30);
        List<MpDayHistoryRecordDto> days = buildDayHistory(dev, startDate, endDate);

        int p = 0, l = 0, a = 0;
        for (MpDayHistoryRecordDto d : days) {
            if (d.onBreakSnapshot()) continue;
            for (MpActivityEntryDto e : d.entries()) {
                if (e.status() == MpAttendanceStatus.PRESENT) p++;
                else if (e.status() == MpAttendanceStatus.LATE) l++;
                else if (e.status() == MpAttendanceStatus.ABSENT) a++;
            }
        }
        int denom = p + l + a;
        double pct = denom == 0 ? 0.0 : Math.round(((p + l * 0.5) / denom) * 1000.0) / 10.0;
        int streak = computeCurrentStreak(days);
        List<Integer> milestones = List.of(7, 15, 30).stream().filter(m -> streak >= m).toList();
        return new MpDevoteeHistoryDto(pct, streak, streak, milestones, days);
    }

    @Transactional
    public MpPreacherDevoteeViewDto getPreacherView(
            AuthenticatedUser currentUser,
            UUID devoteeId,
            LocalDate start,
            LocalDate end
    ) {
        User actor = requireUser(currentUser.userId());
        User devotee = requireUser(devoteeId);
        boolean sameCentrePreacher = actor.getRole() == UserRole.PREACHER
                && actor.getCentre().getId().equals(devotee.getCentre().getId());
        boolean assignedCounsellor = devotee.getCounsellor() != null
                && devotee.getCounsellor().getId().equals(actor.getId());
        if (!sameCentrePreacher && !assignedCounsellor) {
            throw new ForbiddenOperationException("FORBIDDEN", "Not authorised to view this devotee's Morning Program attendance");
        }

        LocalDate endDate = end != null ? end : IstTimeUtil.todayIst();
        LocalDate startDate = start != null ? start : endDate.minusDays(30);
        List<MpDayHistoryRecordDto> days = buildDayHistory(devotee, startDate, endDate);

        Map<String, Integer> reasons = new HashMap<>();
        int p = 0, l = 0, a = 0, breakDays = 0;
        for (MpDayHistoryRecordDto d : days) {
            if (d.onBreakSnapshot()) {
                breakDays++;
                continue;
            }
            for (MpActivityEntryDto e : d.entries()) {
                if (e.status() == MpAttendanceStatus.PRESENT) p++;
                else if (e.status() == MpAttendanceStatus.LATE) l++;
                else if (e.status() == MpAttendanceStatus.ABSENT) a++;
                if (e.reason() != null) reasons.merge(e.reason().getLabel(), 1, Integer::sum);
            }
        }
        int denom = p + l + a;
        double pct = denom == 0 ? 0.0 : Math.round(((p + l * 0.5) / denom) * 1000.0) / 10.0;
        int streak = computeCurrentStreak(days);
        List<MpReasonBreakdownItem> breakdown = reasons.entrySet().stream()
                .map(e -> new MpReasonBreakdownItem(e.getKey(), e.getValue())).toList();

        List<MpActivity> activeActs = ensureDefaultActivities(devotee.getCentre().getId()).stream()
                .filter(MpActivity::isActive).toList();
        List<SadhanaEntry> sadhanaEntries = sadhanaEntryRepo
                .findWithActivitiesByUserIdAndEntryDateBetweenOrderByEntryDateAsc(
                        devotee.getId(), startDate, endDate);
        List<MpMismatchFlagDto> mismatchFlags = computeMismatchFlags(days, activeActs, sadhanaEntries);

        return new MpPreacherDevoteeViewDto(
                devotee.getId(), devotee.getFullName(), devotee.getUniqueId(),
                pct, streak, breakDays, breakdown, mismatchFlags, days
        );
    }

    /**
     * Silent preacher-only cross-check: flags any day (excluding ON_BREAK) where
     * the devotee self-logged ON_TIME in Sadhana for a mapped activity while the
     * MP Incharge recorded LATE or ABSENT. Never sends a push notification.
     */
    public static List<MpMismatchFlagDto> computeMismatchFlags(
            List<MpDayHistoryRecordDto> days,
            List<MpActivity> activities,
            List<SadhanaEntry> sadhanaEntries
    ) {
        Map<String, String> crossCheckByMpCode = activities.stream()
                .filter(a -> a.getSadhanaCrossCheckCode() != null && !a.getSadhanaCrossCheckCode().isBlank())
                .collect(Collectors.toMap(
                        a -> a.getCode().toUpperCase(Locale.ROOT),
                        a -> a.getSadhanaCrossCheckCode().toUpperCase(Locale.ROOT),
                        (x, y) -> x
                ));
        if (crossCheckByMpCode.isEmpty() || sadhanaEntries == null || sadhanaEntries.isEmpty()) {
            return List.of();
        }

        Map<LocalDate, Map<String, String>> sadhanaByDate = new HashMap<>();
        for (SadhanaEntry se : sadhanaEntries) {
            if (se.getActivities() == null) continue;
            Map<String, String> actValues = sadhanaByDate.computeIfAbsent(se.getEntryDate(), k -> new HashMap<>());
            for (SadhanaEntryActivity act : se.getActivities()) {
                if (act.getActivityCode() != null && act.getRawValue() != null) {
                    actValues.put(
                            act.getActivityCode().toUpperCase(Locale.ROOT),
                            act.getRawValue().trim().toUpperCase(Locale.ROOT)
                    );
                }
            }
        }

        List<MpMismatchFlagDto> flags = new ArrayList<>();
        for (MpDayHistoryRecordDto day : days) {
            if (day.onBreakSnapshot()) continue;
            Map<String, String> sadhanaValues = sadhanaByDate.get(day.date());
            if (sadhanaValues == null || sadhanaValues.isEmpty()) continue;

            for (MpActivityEntryDto entry : day.entries()) {
                if (entry.status() != MpAttendanceStatus.LATE && entry.status() != MpAttendanceStatus.ABSENT) {
                    continue;
                }
                String sadhanaCode = crossCheckByMpCode.get(entry.activityCode().toUpperCase(Locale.ROOT));
                if (sadhanaCode == null) continue;
                String rawVal = sadhanaValues.get(sadhanaCode);
                if ("ON_TIME".equalsIgnoreCase(rawVal)) {
                    flags.add(new MpMismatchFlagDto(
                            day.date(),
                            entry.activityCode(),
                            entry.activityName(),
                            entry.status(),
                            rawVal
                    ));
                }
            }
        }
        return flags;
    }

    private List<MpDayHistoryRecordDto> buildDayHistory(User devotee, LocalDate start, LocalDate end) {
        UUID centreId = devotee.getCentre().getId();
        List<MpActivity> activeActs = ensureDefaultActivities(centreId).stream()
                .filter(MpActivity::isActive)
                .sorted(Comparator.comparingInt(MpActivity::getDisplayOrder))
                .toList();
        List<MpAttendanceRecord> records = recordRepo
                .findByDevoteeIdAndAttendanceDateBetweenOrderByAttendanceDateDesc(devotee.getId(), start, end);
        Map<LocalDate, List<MpAttendanceRecord>> byDate = records.stream()
                .collect(Collectors.groupingBy(MpAttendanceRecord::getAttendanceDate));

        List<LocalDate> dates = byDate.keySet().stream().sorted(Comparator.reverseOrder()).toList();
        List<MpDayHistoryRecordDto> out = new ArrayList<>();
        for (LocalDate d : dates) {
            List<MpAttendanceRecord> dayRecs = byDate.get(d);
            boolean isBreak = dayRecs.stream().anyMatch(MpAttendanceRecord::isOnBreakSnapshot);
            Map<UUID, MpAttendanceRecord> byAct = dayRecs.stream()
                    .collect(Collectors.toMap(MpAttendanceRecord::getActivityId, r -> r, (x, y) -> y));
            List<MpActivityEntryDto> entries = activeActs.stream().map(act -> {
                if (isBreak) {
                    return new MpActivityEntryDto(act.getId(), act.getCode(), act.getName(),
                            MpAttendanceStatus.ON_BREAK, null, null, null);
                }
                MpAttendanceRecord r = byAct.get(act.getId());
                return new MpActivityEntryDto(act.getId(), act.getCode(), act.getName(),
                        r != null ? r.getStatus() : MpAttendanceStatus.UNMARKED,
                        r != null ? r.getReason() : null,
                        r != null ? r.getCustomNote() : null,
                        r != null ? r.getUpdatedAt() : null);
            }).toList();
            out.add(new MpDayHistoryRecordDto(d, isBreak, entries));
        }
        return out;
    }

    private int computeCurrentStreak(List<MpDayHistoryRecordDto> descDays) {
        int streak = 0;
        for (MpDayHistoryRecordDto d : descDays) {
            if (d.onBreakSnapshot()) continue;
            boolean full = !d.entries().isEmpty()
                    && d.entries().stream().allMatch(e -> e.status() == MpAttendanceStatus.PRESENT);
            if (full) streak++;
            else break;
        }
        return streak;
    }

    private MpActivityDto toActivityDto(MpActivity a) {
        return new MpActivityDto(a.getId(), a.getCentreId(), a.getCode(), a.getName(),
                a.getSadhanaCrossCheckCode(), a.getDisplayOrder(), a.isActive());
    }

    private MpAppointmentDto toAppointmentDto(MpAppointment a) {
        return new MpAppointmentDto(a.getId(), a.getCentreId(), a.getDevoteeId(), a.getDevoteeName(),
                a.getDevoteeUniqueId(), a.getAppointmentType(), a.getStatus(), a.getAppointedByName(),
                a.getStartedAt(), a.getEndedAt(), a.getEndReason());
    }

    private MpHandoverDto toHandoverDto(MpHandover h) {
        return new MpHandoverDto(h.getId(), h.getCentreId(), h.getFromDevoteeId(), h.getFromDevoteeName(),
                h.getToDevoteeId(), h.getToDevoteeName(), h.getStatus(), h.getNote(),
                h.getRejectionReason(), h.getCreatedAt(), h.getDecidedAt(), h.getReclaimedAt());
    }
}

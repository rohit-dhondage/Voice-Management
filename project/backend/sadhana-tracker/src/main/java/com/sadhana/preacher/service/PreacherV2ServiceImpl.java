package com.sadhana.preacher.service;

import com.sadhana.centre.dto.CentreTransferResponse;
import com.sadhana.centre.repository.CentreTransferRequestRepository;
import com.sadhana.centre.service.CentreTransferService;
import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.counsellor.dto.CounsellorChangeResponse;
import com.sadhana.counsellor.repository.CounsellorChangeRequestRepository;
import com.sadhana.counsellor.service.CounsellorService;
import com.sadhana.group.entity.SadhanaGroup;
import com.sadhana.group.repository.SadhanaGroupRepository;
import com.sadhana.preacher.dto.MonitoredDevoteeItemResponse;
import com.sadhana.preacher.dto.PreacherRequestDataResponse;
import com.sadhana.preacher.dto.PromoteGroupRequest;
import com.sadhana.preacher.dto.ResidenceStatusUpdateRequest;
import com.sadhana.preacher.dto.SuspendDevoteeRequest;
import com.sadhana.sadhana.dto.AnalyticsPeriod;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse;
import com.sadhana.sadhana.dto.SadhanaWeekResponse;
import com.sadhana.sadhana.service.SadhanaAnalyticsService;
import com.sadhana.sadhana.service.SadhanaService;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaMapper;
import com.sadhana.seva.entity.SevaAssignment;
import com.sadhana.seva.entity.SevaAssignmentStatus;
import com.sadhana.seva.repository.SevaAssignmentRepository;
import com.sadhana.user.dto.ResidenceStatusChangeResponse;
import com.sadhana.user.dto.UserProfileMapper;
import com.sadhana.user.dto.UserProfileResponse;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.ResidenceStatusChangeRequestRepository;
import com.sadhana.user.repository.UserAuditHistoryRepository;
import com.sadhana.user.repository.UserRepository;
import com.sadhana.user.service.ResidenceStatusService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class PreacherV2ServiceImpl implements PreacherV2Service {

    private final UserRepository userRepository;
    private final UserAuditHistoryRepository auditRepository;
    private final SadhanaGroupRepository groupRepository;
    private final SevaAssignmentRepository sevaAssignmentRepository;
    private final SadhanaService sadhanaService;
    private final SadhanaAnalyticsService sadhanaAnalyticsService;
    private final UserProfileMapper userProfileMapper;
    private final SevaMapper sevaMapper;
    private final CounsellorService counsellorService;
    private final ResidenceStatusService residenceStatusService;
    private final CentreTransferService centreTransferService;
    private final CounsellorChangeRequestRepository counsellorChangeRepository;
    private final ResidenceStatusChangeRequestRepository residenceChangeRepository;
    private final CentreTransferRequestRepository centreTransferRepository;

    public PreacherV2ServiceImpl(
            UserRepository userRepository,
            UserAuditHistoryRepository auditRepository,
            SadhanaGroupRepository groupRepository,
            SevaAssignmentRepository sevaAssignmentRepository,
            SadhanaService sadhanaService,
            SadhanaAnalyticsService sadhanaAnalyticsService,
            UserProfileMapper userProfileMapper,
            SevaMapper sevaMapper,
            CounsellorService counsellorService,
            ResidenceStatusService residenceStatusService,
            CentreTransferService centreTransferService,
            CounsellorChangeRequestRepository counsellorChangeRepository,
            ResidenceStatusChangeRequestRepository residenceChangeRepository,
            CentreTransferRequestRepository centreTransferRepository
    ) {
        this.userRepository = userRepository;
        this.auditRepository = auditRepository;
        this.groupRepository = groupRepository;
        this.sevaAssignmentRepository = sevaAssignmentRepository;
        this.sadhanaService = sadhanaService;
        this.sadhanaAnalyticsService = sadhanaAnalyticsService;
        this.userProfileMapper = userProfileMapper;
        this.sevaMapper = sevaMapper;
        this.counsellorService = counsellorService;
        this.residenceStatusService = residenceStatusService;
        this.centreTransferService = centreTransferService;
        this.counsellorChangeRepository = counsellorChangeRepository;
        this.residenceChangeRepository = residenceChangeRepository;
        this.centreTransferRepository = centreTransferRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public Page<MonitoredDevoteeItemResponse> listMonitoredDevotees(
            UUID preacherId, UUID groupId, String search, Pageable pageable) {
        User preacher = requireActivePreacher(preacherId);

        Map<UUID, User> byId = new LinkedHashMap<>();
        Map<UUID, String> relationById = new LinkedHashMap<>();

        for (User u : userRepository.findByCounsellorIdOrderByFullNameAsc(preacherId)) {
            if (u.getRole() == UserRole.DEVOTEE) {
                byId.put(u.getId(), u);
                relationById.put(u.getId(), "COUNSELEE");
            }
        }
        for (User u : userRepository.findByCentreIdAndRoleOrderByFullNameAsc(
                preacher.getCentre().getId(), UserRole.DEVOTEE)) {
            if (u.getResidenceStatus() == ResidenceStatus.ACTIVE_RESIDENT) {
                byId.putIfAbsent(u.getId(), u);
                relationById.merge(u.getId(), "RESIDENT", (a, b) -> "BOTH");
            }
        }

        String q = search != null && !search.isBlank() ? search.trim().toLowerCase() : null;
        List<MonitoredDevoteeItemResponse> filtered = byId.values().stream()
                .filter(u -> groupId == null || (u.getGroup() != null && groupId.equals(u.getGroup().getId())))
                .filter(u -> q == null
                        || u.getFullName().toLowerCase().contains(q)
                        || u.getUniqueId().toLowerCase().contains(q))
                .map(u -> new MonitoredDevoteeItemResponse(
                        u.getId(),
                        u.getUniqueId(),
                        u.getFullName(),
                        u.getCentre().getName(),
                        u.getGroup() != null ? u.getGroup().getName() : null,
                        u.getResidenceStatus().name(),
                        u.getAccountStatus().name(),
                        relationById.get(u.getId())
                ))
                .toList();

        int start = (int) pageable.getOffset();
        if (start >= filtered.size()) {
            return new PageImpl<>(List.of(), pageable, filtered.size());
        }
        int end = Math.min(start + pageable.getPageSize(), filtered.size());
        return new PageImpl<>(filtered.subList(start, end), pageable, filtered.size());
    }

    @Override
    @Transactional
    public UserProfileResponse suspendDevotee(
            UUID preacherId, UUID devoteeId, SuspendDevoteeRequest request) {
        User preacher = requireActivePreacher(preacherId);
        User devotee = requireDevoteeInScope(preacher, devoteeId);

        if (devotee.getAccountStatus() == AccountStatus.SUSPENDED) {
            throw new BusinessConflictException("ALREADY_SUSPENDED", "Devotee account is already suspended.");
        }
        String prev = devotee.getAccountStatus().name();
        devotee.setAccountStatus(AccountStatus.SUSPENDED);
        userRepository.save(devotee);

        releaseFutureSevas(devoteeId);
        auditRepository.save(new UserAuditHistory(
                devoteeId, "ACCOUNT_SUSPENDED", preacher.getId(), preacher.getFullName(),
                prev, AccountStatus.SUSPENDED.name(), request != null ? request.reason() : null));
        return userProfileMapper.toProfileResponse(devotee);
    }

    @Override
    @Transactional
    public UserProfileResponse reactivateDevotee(
            UUID preacherId, UUID devoteeId, SuspendDevoteeRequest request) {
        User preacher = requireActivePreacher(preacherId);
        User devotee = requireDevoteeInScope(preacher, devoteeId);

        if (devotee.getAccountStatus() == AccountStatus.ACTIVE) {
            throw new BusinessConflictException("ALREADY_ACTIVE", "Devotee account is already active.");
        }
        String prev = devotee.getAccountStatus().name();
        devotee.setAccountStatus(AccountStatus.ACTIVE);
        userRepository.save(devotee);

        auditRepository.save(new UserAuditHistory(
                devoteeId, "ACCOUNT_REACTIVATED", preacher.getId(), preacher.getFullName(),
                prev, AccountStatus.ACTIVE.name(), request != null ? request.reason() : null));
        return userProfileMapper.toProfileResponse(devotee);
    }

    @Override
    @Transactional
    public UserProfileResponse updateResidenceStatus(
            UUID preacherId, UUID devoteeId, ResidenceStatusUpdateRequest request) {
        User preacher = requireActivePreacher(preacherId);
        User devotee = requireDevoteeInScope(preacher, devoteeId);

        if (devotee.getResidenceStatus() == request.residenceStatus()) {
            return userProfileMapper.toProfileResponse(devotee);
        }
        String prev = devotee.getResidenceStatus().name();
        devotee.setResidenceStatus(request.residenceStatus());
        userRepository.save(devotee);

        if (request.residenceStatus() == ResidenceStatus.NON_RESIDENT) {
            releaseFutureSevas(devoteeId);
        }

        auditRepository.save(new UserAuditHistory(
                devoteeId, "RESIDENCE_STATUS_UPDATED_BY_PREACHER",
                preacher.getId(), preacher.getFullName(),
                prev, request.residenceStatus().name(), request.reason()));
        return userProfileMapper.toProfileResponse(devotee);
    }

    @Override
    @Transactional
    public UserProfileResponse promoteCounselee(
            UUID preacherId, UUID devoteeId, PromoteGroupRequest request) {
        User preacher = requireActivePreacher(preacherId);
        User devotee = userRepository.findWithDetailsById(devoteeId)
                .orElseThrow(() -> new ResourceNotFoundException("User", devoteeId));
        if (devotee.getCounsellor() == null || !devotee.getCounsellor().getId().equals(preacherId)) {
            throw new ForbiddenOperationException(
                    "NOT_ASSIGNED_COUNSELLOR", "Only the devotee's assigned counsellor can promote their group.");
        }

        SadhanaGroup targetGroup = groupRepository.findByIdAndActiveTrue(request.targetGroupId())
                .orElseThrow(() -> new ResourceNotFoundException("SadhanaGroup", request.targetGroupId()));

        String prevGroup = devotee.getGroup() != null ? devotee.getGroup().getName() : null;
        devotee.setGroup(targetGroup);
        userRepository.save(devotee);

        auditRepository.save(new UserAuditHistory(
                devoteeId, "GROUP_PROMOTED", preacher.getId(), preacher.getFullName(),
                prevGroup, targetGroup.getName(), request.reason()));
        return userProfileMapper.toProfileResponse(devotee);
    }

    @Override
    @Transactional(readOnly = true)
    public List<SadhanaWeekResponse> getDevoteeSadhanaHistory(
            UUID preacherId, UUID devoteeId, LocalDate fromDate, LocalDate toDate) {
        User preacher = requireActivePreacher(preacherId);
        requireDevoteeInScope(preacher, devoteeId);

        LocalDate end = toDate != null ? IstTimeUtil.weekStartMonday(toDate) : IstTimeUtil.weekStartMonday(IstTimeUtil.todayIst());
        LocalDate start = fromDate != null ? IstTimeUtil.weekStartMonday(fromDate) : end.minusWeeks(4);
        if (start.isAfter(end)) {
            throw new BadRequestException("INVALID_DATE_RANGE", "fromDate must not be after toDate.");
        }

        List<SadhanaWeekResponse> weeks = new ArrayList<>();
        LocalDate cursor = end;
        while (!cursor.isBefore(start) && weeks.size() < 26) {
            weeks.add(sadhanaService.getWeek(devoteeId, cursor));
            cursor = cursor.minusWeeks(1);
        }
        return weeks;
    }

    @Override
    @Transactional(readOnly = true)
    public SadhanaAnalyticsResponse getDevoteeAnalytics(
            UUID preacherId, UUID devoteeId, AnalyticsPeriod period) {
        User preacher = requireActivePreacher(preacherId);
        requireDevoteeInScope(preacher, devoteeId);
        return sadhanaAnalyticsService.getAnalytics(devoteeId, period);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<SevaAssignmentResponse> getDevoteeSevaHistory(
            UUID preacherId, UUID devoteeId, Pageable pageable) {
        User preacher = requireActivePreacher(preacherId);
        requireDevoteeInScope(preacher, devoteeId);

        return sevaAssignmentRepository
                .findByDevoteeIdOrderByAssignmentDateDesc(devoteeId, pageable)
                .map(sevaMapper::toAssignmentResponse);
    }

    @Override
    @Transactional(readOnly = true)
    public Page<PreacherRequestDataResponse> listPendingRequests(UUID preacherId, Pageable pageable) {
        requireActivePreacher(preacherId);
        List<PreacherRequestDataResponse> combined = new ArrayList<>();

        for (CounsellorChangeResponse c : counsellorService.listPendingForCounsellor(preacherId, Pageable.unpaged())) {
            String name = userRepository.findById(c.devoteeId()).map(User::getFullName).orElse(null);
            combined.add(new PreacherRequestDataResponse(
                    c.id(), "COUNSELLOR_CHANGE", c.devoteeId(), name, c.status(), c.createdAt()));
        }
        for (ResidenceStatusChangeResponse r : residenceStatusService.listPendingForCounsellor(preacherId, Pageable.unpaged())) {
            String name = userRepository.findById(r.userId()).map(User::getFullName).orElse(null);
            combined.add(new PreacherRequestDataResponse(
                    r.id(), "RESIDENCE_STATUS_CHANGE", r.userId(), name, r.status(), r.createdAt()));
        }
        for (CentreTransferResponse t : centreTransferService.listPendingForPreacher(preacherId, Pageable.unpaged())) {
            String name = userRepository.findById(t.userId()).map(User::getFullName).orElse(null);
            combined.add(new PreacherRequestDataResponse(
                    t.id(), "CENTRE_TRANSFER", t.userId(), name, "PENDING", t.createdAt()));
        }

        combined.sort(java.util.Comparator.comparing(PreacherRequestDataResponse::createdAt));
        int start = (int) pageable.getOffset();
        if (start >= combined.size()) {
            return new PageImpl<>(List.of(), pageable, combined.size());
        }
        int end = Math.min(start + pageable.getPageSize(), combined.size());
        return new PageImpl<>(combined.subList(start, end), pageable, combined.size());
    }

    @Override
    @Transactional
    public PreacherRequestDataResponse decidePendingRequest(
            UUID preacherId, UUID requestId, DecisionRequest decision) {
        requireActivePreacher(preacherId);
        if (counsellorChangeRepository.existsById(requestId)) {
            CounsellorChangeResponse res = counsellorService.decideChangeRequest(preacherId, requestId, decision);
            String name = userRepository.findById(res.devoteeId()).map(User::getFullName).orElse(null);
            return new PreacherRequestDataResponse(
                    res.id(), "COUNSELLOR_CHANGE", res.devoteeId(), name, res.status(), res.createdAt());
        }
        if (residenceChangeRepository.existsById(requestId)) {
            ResidenceStatusChangeResponse res = residenceStatusService.decideRequest(preacherId, requestId, decision);
            String name = userRepository.findById(res.userId()).map(User::getFullName).orElse(null);
            return new PreacherRequestDataResponse(
                    res.id(), "RESIDENCE_STATUS_CHANGE", res.userId(), name, res.status(), res.createdAt());
        }
        if (centreTransferRepository.existsById(requestId)) {
            CentreTransferResponse res = centreTransferService.decideTransferRequest(preacherId, requestId, decision);
            String name = userRepository.findById(res.userId()).map(User::getFullName).orElse(null);
            String mappedStatus = "REJECTED".equals(res.status()) ? "REJECTED"
                    : ("APPROVED".equals(res.status()) ? "APPROVED" : "PENDING");
            return new PreacherRequestDataResponse(
                    res.id(), "CENTRE_TRANSFER", res.userId(), name, mappedStatus, res.createdAt());
        }
        throw new ResourceNotFoundException("PreacherRequest", requestId);
    }

    private void releaseFutureSevas(UUID devoteeId) {
        LocalDate todayIst = IstTimeUtil.todayIst();
        List<SevaAssignment> future = sevaAssignmentRepository
                .findByDevoteeIdAndAssignmentDateBetweenAndStatusNot(
                        devoteeId, todayIst, todayIst.plusYears(1), SevaAssignmentStatus.RELEASED);
        if (!future.isEmpty()) {
            future.forEach(a -> a.setStatus(SevaAssignmentStatus.RELEASED));
            sevaAssignmentRepository.saveAll(future);
        }
    }

    private User requireActivePreacher(UUID preacherId) {
        User preacher = userRepository.findWithDetailsById(preacherId)
                .orElseThrow(() -> new ResourceNotFoundException("Preacher", preacherId));
        if (preacher.getRole() != UserRole.PREACHER || preacher.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new ForbiddenOperationException(
                    "PREACHER_ACCESS_REQUIRED", "Only an active authorised preacher may perform this action.");
        }
        return preacher;
    }

    private User requireDevoteeInScope(User preacher, UUID devoteeId) {
        User devotee = userRepository.findWithDetailsById(devoteeId)
                .orElseThrow(() -> new ResourceNotFoundException("Devotee", devoteeId));
        if (devotee.getRole() != UserRole.DEVOTEE) {
            throw new BadRequestException("NOT_A_DEVOTEE", "Target user must be a devotee.");
        }
        boolean isCounselee = devotee.getCounsellor() != null
                && devotee.getCounsellor().getId().equals(preacher.getId());
        boolean isSameCentre = devotee.getCentre().getId().equals(preacher.getCentre().getId());
        if (!isCounselee && !isSameCentre) {
            throw new ForbiddenOperationException(
                    "OUT_OF_SCOPE", "Devotee is outside your counselling and centre monitoring scope.");
        }
        return devotee;
    }
}

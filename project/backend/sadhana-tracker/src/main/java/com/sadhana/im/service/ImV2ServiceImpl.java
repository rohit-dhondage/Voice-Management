package com.sadhana.im.service;

import com.sadhana.common.exception.BadRequestException;
import com.sadhana.common.exception.BusinessConflictException;
import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.common.util.IstTimeUtil;
import com.sadhana.im.dto.CustomSevaCreateRequest;
import com.sadhana.im.dto.CustomSevaUpdateRequest;
import com.sadhana.im.dto.ImAppointmentResponse;
import com.sadhana.im.dto.ImAppointmentTerminateRequest;
import com.sadhana.im.dto.ImDevoteeItemResponse;
import com.sadhana.im.dto.SevaCatalogueCapacityRequest;
import com.sadhana.im.entity.ImAppointment;
import com.sadhana.im.entity.ImAppointmentStatus;
import com.sadhana.im.repository.ImAppointmentRepository;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaCatalogueItemResponse;
import com.sadhana.seva.dto.SevaMapper;
import com.sadhana.seva.entity.OfferingWindowType;
import com.sadhana.seva.entity.SevaAssignment;
import com.sadhana.seva.entity.SevaAssignmentStatus;
import com.sadhana.seva.entity.SevaAuditHistory;
import com.sadhana.seva.entity.SevaCatalogueItem;
import com.sadhana.seva.repository.SevaAssignmentRepository;
import com.sadhana.seva.repository.SevaAuditHistoryRepository;
import com.sadhana.seva.repository.SevaCatalogueRepository;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import com.sadhana.user.repository.UserBreakPeriodRepository;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class ImV2ServiceImpl implements ImV2Service {

    private final UserRepository userRepository;
    private final UserBreakPeriodRepository breakPeriodRepository;
    private final SevaCatalogueRepository catalogueRepository;
    private final SevaAssignmentRepository assignmentRepository;
    private final SevaAuditHistoryRepository auditRepository;
    private final ImAppointmentRepository appointmentRepository;
    private final SevaMapper sevaMapper;

    public ImV2ServiceImpl(
            UserRepository userRepository,
            UserBreakPeriodRepository breakPeriodRepository,
            SevaCatalogueRepository catalogueRepository,
            SevaAssignmentRepository assignmentRepository,
            SevaAuditHistoryRepository auditRepository,
            ImAppointmentRepository appointmentRepository,
            SevaMapper sevaMapper
    ) {
        this.userRepository = userRepository;
        this.breakPeriodRepository = breakPeriodRepository;
        this.catalogueRepository = catalogueRepository;
        this.assignmentRepository = assignmentRepository;
        this.auditRepository = auditRepository;
        this.appointmentRepository = appointmentRepository;
        this.sevaMapper = sevaMapper;
    }

    @Override
    @Transactional(readOnly = true)
    public List<SevaAssignmentResponse> getSevaDay(AuthenticatedUser imUser, LocalDate date) {
        User im = requireActiveIm(imUser);
        LocalDate target = date != null ? date : IstTimeUtil.todayIst();
        return assignmentRepository
                .findByCentreIdAndAssignmentDateAndStatusNot(im.getCentre().getId(), target, SevaAssignmentStatus.RELEASED)
                .stream()
                .map(sevaMapper::toAssignmentResponse)
                .toList();
    }

    @Override
    @Transactional
    public void releaseAssignment(AuthenticatedUser imUser, UUID assignmentId) {
        User im = requireActiveIm(imUser);
        SevaAssignment assignment = assignmentRepository.findById(assignmentId)
                .orElseThrow(() -> new ResourceNotFoundException("SevaAssignment", assignmentId));
        if (!assignment.getCentreId().equals(im.getCentre().getId())) {
            throw new ForbiddenOperationException("CENTRE_MISMATCH", "Assignment belongs to another centre.");
        }
        if (assignment.getStatus() == SevaAssignmentStatus.RELEASED) {
            return;
        }
        String prev = assignment.getStatus().name();
        assignment.setStatus(SevaAssignmentStatus.RELEASED);
        assignmentRepository.save(assignment);
        auditRepository.save(new SevaAuditHistory(
                "SEVA_ASSIGNMENT", assignmentId, "RELEASED_BY_IM",
                im.getId(), im.getFullName(), prev, SevaAssignmentStatus.RELEASED.name(), null));
    }

    @Override
    @Transactional(readOnly = true)
    public Page<ImDevoteeItemResponse> listCentreDevotees(AuthenticatedUser imUser, Pageable pageable) {
        User im = requireActiveIm(imUser);
        List<ImDevoteeItemResponse> all = userRepository
                .findByCentreIdAndRoleAndAccountStatusAndResidenceStatus(
                        im.getCentre().getId(), UserRole.DEVOTEE, AccountStatus.ACTIVE, ResidenceStatus.ACTIVE_RESIDENT)
                .stream()
                .map(this::toImDevoteeItem)
                .toList();
        int start = (int) pageable.getOffset();
        if (start >= all.size()) {
            return new PageImpl<>(List.of(), pageable, all.size());
        }
        int end = Math.min(start + pageable.getPageSize(), all.size());
        return new PageImpl<>(all.subList(start, end), pageable, all.size());
    }

    @Override
    @Transactional
    public ImDevoteeItemResponse endDevoteeBreak(AuthenticatedUser imUser, UUID devoteeId) {
        User im = requireActiveIm(imUser);
        User devotee = userRepository.findWithDetailsById(devoteeId)
                .orElseThrow(() -> new ResourceNotFoundException("User", devoteeId));
        if (!devotee.getCentre().getId().equals(im.getCentre().getId())) {
            throw new ForbiddenOperationException("CENTRE_MISMATCH", "Devotee belongs to another centre.");
        }
        if (devotee.isOnBreak()) {
            devotee.setOnBreak(false);
            userRepository.save(devotee);
            breakPeriodRepository.findTopByUserIdAndEndDateIstIsNullOrderByStartDateIstDesc(devoteeId)
                    .ifPresent(period -> {
                        period.setEndDateIst(IstTimeUtil.todayIst());
                        breakPeriodRepository.save(period);
                    });
        }
        return toImDevoteeItem(devotee);
    }

    @Override
    @Transactional
    public SevaCatalogueItemResponse createCustomSeva(AuthenticatedUser imUser, CustomSevaCreateRequest request) {
        User im = requireActiveIm(imUser);
        if (request.sevaDate().isBefore(IstTimeUtil.todayIst())) {
            throw new BadRequestException("PAST_DATE_NOT_ALLOWED", "Custom Seva date cannot be in the past.");
        }
        SevaCatalogueItem item = new SevaCatalogueItem(
                im.getCentre().getId(),
                request.name().trim(),
                request.description() != null ? request.description().trim() : null,
                request.capacityPerDay(),
                null,
                OfferingWindowType.NONE
        );
        item.setCustom(true);
        item.setCustomDate(request.sevaDate());
        item.setCreatedByUserId(im.getId());
        return sevaMapper.toCatalogueResponse(catalogueRepository.save(item));
    }

    @Override
    @Transactional
    public SevaCatalogueItemResponse updateCustomSeva(
            AuthenticatedUser imUser, UUID sevaId, CustomSevaUpdateRequest request) {
        User im = requireActiveIm(imUser);
        SevaCatalogueItem item = catalogueRepository
                .findByIdAndCentreIdAndActiveTrue(sevaId, im.getCentre().getId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaCatalogueItem", sevaId));
        if (!item.isCustom()) {
            throw new BadRequestException("NOT_CUSTOM_SEVA", "Only custom Sevas can be edited via this endpoint.");
        }
        if (request.name() != null && !request.name().isBlank()) {
            item.setName(request.name().trim());
        }
        if (request.dates() != null && !request.dates().isEmpty()) {
            LocalDate firstDate = request.dates().get(0);
            if (firstDate.isBefore(IstTimeUtil.todayIst())) {
                throw new BadRequestException("PAST_DATE_NOT_ALLOWED", "Custom Seva date cannot be in the past.");
            }
            item.setCustomDate(firstDate);
        }
        if (request.capacity() != null) {
            item.setCapacityPerDay(request.capacity());
        }
        if (request.active() != null) {
            item.setActive(request.active());
        }
        return sevaMapper.toCatalogueResponse(catalogueRepository.save(item));
    }

    @Override
    @Transactional
    public void deleteCustomSeva(AuthenticatedUser imUser, UUID sevaId) {
        User im = requireActiveIm(imUser);
        SevaCatalogueItem item = catalogueRepository
                .findByIdAndCentreIdAndActiveTrue(sevaId, im.getCentre().getId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaCatalogueItem", sevaId));
        if (!item.isCustom()) {
            throw new BadRequestException("NOT_CUSTOM_SEVA", "Only custom Sevas can be deleted.");
        }
        item.setActive(false);
        catalogueRepository.save(item);
    }

    @Override
    @Transactional
    public SevaCatalogueItemResponse updateCatalogueCapacity(
            AuthenticatedUser imUser, UUID sevaId, SevaCatalogueCapacityRequest request) {
        User im = requireActiveIm(imUser);
        SevaCatalogueItem item = catalogueRepository
                .findByIdAndCentreIdAndActiveTrue(sevaId, im.getCentre().getId())
                .orElseThrow(() -> new ResourceNotFoundException("SevaCatalogueItem", sevaId));

        LocalDate todayIst = IstTimeUtil.todayIst();
        Map<LocalDate, Long> futureCounts = assignmentRepository
                .findBySevaIdAndAssignmentDateGreaterThanEqualAndStatusNot(
                        sevaId, todayIst, SevaAssignmentStatus.RELEASED)
                .stream()
                .collect(Collectors.groupingBy(SevaAssignment::getAssignmentDate, Collectors.counting()));

        long maxBooked = futureCounts.values().stream().mapToLong(Long::longValue).max().orElse(0L);
        if (request.capacityPerDay() < maxBooked) {
            throw new BusinessConflictException(
                    "CAPACITY_BELOW_BOOKED",
                    "Capacity cannot be less than already booked count (" + maxBooked + ") on upcoming dates.");
        }

        item.setCapacityPerDay(request.capacityPerDay());
        return sevaMapper.toCatalogueResponse(catalogueRepository.save(item));
    }

    @Override
    @Transactional
    public ImAppointmentResponse resignAsIm(AuthenticatedUser imUser, ImAppointmentTerminateRequest request) {
        User im = requireActiveIm(imUser);
        ImAppointment active = appointmentRepository
                .findByCentreIdAndStatus(im.getCentre().getId(), ImAppointmentStatus.ACTIVE)
                .orElseThrow(() -> new BusinessConflictException("NO_ACTIVE_IM", "No active IM appointment found."));

        if (!active.getDevoteeId().equals(im.getId())) {
            throw new ForbiddenOperationException("NOT_APPOINTED_IM", "You are not the active appointed IM.");
        }

        active.setStatus(ImAppointmentStatus.ENDED);
        active.setEndedAt(Instant.now());
        active.setEndedById(im.getId());
        if (request != null && request.reason() != null) {
            active.setTerminationReason(request.reason().trim());
        }
        im.setActiveIm(false);
        userRepository.save(im);

        ImAppointment saved = appointmentRepository.save(active);
        return new ImAppointmentResponse(
                saved.getId(),
                saved.getCentreId(),
                saved.getDevoteeId(),
                saved.getDevoteeName(),
                saved.getStatus().name(),
                saved.getStartedAt(),
                saved.getEndedAt()
        );
    }

    private User requireActiveIm(AuthenticatedUser actor) {
        User user = userRepository.findWithDetailsById(actor.userId())
                .orElseThrow(() -> new ResourceNotFoundException("User", actor.userId()));
        if (!user.isActiveIm() || user.getRole() != UserRole.DEVOTEE || user.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new ForbiddenOperationException(
                    "IM_ACCESS_REQUIRED", "Only an active appointed IM may perform this action.");
        }
        return user;
    }

    private ImDevoteeItemResponse toImDevoteeItem(User u) {
        return new ImDevoteeItemResponse(
                u.getId(),
                u.getUniqueId(),
                u.getFullName(),
                u.getGroup() != null ? u.getGroup().getName() : null,
                u.isOnBreak(),
                u.isActiveIm()
        );
    }
}

package com.sadhana.user.dto;

import com.sadhana.centre.dto.CentreSummaryResponse;
import com.sadhana.group.dto.GroupSummaryResponse;
import com.sadhana.morningprogram.entity.MpAppointment;
import com.sadhana.morningprogram.entity.MpAppointmentStatus;
import com.sadhana.morningprogram.entity.MpHandoverStatus;
import com.sadhana.morningprogram.repository.MpAppointmentRepository;
import com.sadhana.morningprogram.repository.MpHandoverRepository;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import org.springframework.stereotype.Component;

import java.util.Optional;

/**
 * Maps {@link User} and {@link UserAuditHistory} entities to safe API response DTOs.
 */
@Component
public class UserProfileMapper {

    private final MpAppointmentRepository mpAppointmentRepo;
    private final MpHandoverRepository mpHandoverRepo;

    public UserProfileMapper(
            MpAppointmentRepository mpAppointmentRepo,
            MpHandoverRepository mpHandoverRepo
    ) {
        this.mpAppointmentRepo = mpAppointmentRepo;
        this.mpHandoverRepo = mpHandoverRepo;
    }

    public UserProfileResponse toProfileResponse(User user) {
        boolean hasHead = user.getCentre().getHeadPreacherId() != null;
        CentreSummaryResponse centre = new CentreSummaryResponse(
                user.getCentre().getId(), user.getCentre().getName(), hasHead);

        boolean isCentreHead = user.getRole() == com.sadhana.user.entity.UserRole.PREACHER
                && user.getCentre().getHeadPreacherId() != null
                && user.getCentre().getHeadPreacherId().equals(user.getId());

        GroupSummaryResponse group = user.getGroup() != null
                ? new GroupSummaryResponse(user.getGroup().getId(), user.getGroup().getName())
                : null;

        UserProfileResponse.CounsellorRefResponse counsellor = user.getCounsellor() != null
                ? new UserProfileResponse.CounsellorRefResponse(
                        user.getCounsellor().getId(),
                        user.getCounsellor().getFullName(),
                        user.getCounsellor().getCentre().getId(),
                        user.getCounsellor().getCentre().getName())
                : null;

        Optional<MpAppointment> mpAppt =
                mpAppointmentRepo.findByDevoteeIdAndStatus(user.getId(), MpAppointmentStatus.ACTIVE);
        boolean isTemporaryDelegate = mpAppt.isEmpty()
                && mpHandoverRepo.existsByToDevoteeIdAndStatus(user.getId(), MpHandoverStatus.ACTIVE);

        boolean isMpIncharge = mpAppt.isPresent() || isTemporaryDelegate;
        String mpInchargeType = mpAppt.map(a -> a.getAppointmentType().name())
                .orElse(isTemporaryDelegate ? "TEMPORARY" : null);

        String centreDesignation = user.isActiveIm()
                ? "IM"
                : (isMpIncharge ? "MORNING_PROGRAM_INCHARGE" : null);

        return new UserProfileResponse(
                user.getId(),
                user.getUniqueId(),
                user.getFullName(),
                user.getEmail(),
                user.getMobileNumber(),
                user.getRole().name(),
                user.isActiveIm(),
                isCentreHead,
                user.isOnBreak(),
                user.isDailySadhanaReminderEnabled(),
                centre,
                group,
                counsellor,
                user.getResidenceStatus().name(),
                user.getAccountStatus().name(),
                user.getRejectionReason(),
                user.getProfilePhotoUrl(),
                user.getCreatedAt(),
                isMpIncharge,
                mpInchargeType,
                centreDesignation
        );
    }

    public AuditHistoryItemResponse toAuditResponse(UserAuditHistory item) {
        return new AuditHistoryItemResponse(
                item.getId(),
                item.getAction(),
                item.getActorId(),
                item.getActorName(),
                item.getActorType(),
                item.getPreviousValue(),
                item.getNewValue(),
                item.getReason(),
                item.getCreatedAt()
        );
    }
}

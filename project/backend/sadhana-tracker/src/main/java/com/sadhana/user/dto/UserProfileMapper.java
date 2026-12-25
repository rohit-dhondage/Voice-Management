package com.sadhana.user.dto;

import com.sadhana.centre.dto.CentreSummaryResponse;
import com.sadhana.group.dto.GroupSummaryResponse;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserAuditHistory;
import org.springframework.stereotype.Component;

/**
 * Maps {@link User} and {@link UserAuditHistory} entities to safe API response DTOs.
 */
@Component
public class UserProfileMapper {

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
                user.getCreatedAt()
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

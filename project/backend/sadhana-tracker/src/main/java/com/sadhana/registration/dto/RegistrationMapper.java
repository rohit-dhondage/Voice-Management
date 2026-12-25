package com.sadhana.registration.dto;

import com.sadhana.registration.entity.RegistrationRequest;
import com.sadhana.user.entity.User;
import org.springframework.stereotype.Component;

/**
 * Maps registration entities to API response DTOs.
 */
@Component
public class RegistrationMapper {

    public RegistrationStatusResponse toStatusResponse(RegistrationRequest request) {
        return new RegistrationStatusResponse(
                request.getId(),
                request.getStatus().name(),
                request.getRegistrationType().name(),
                request.getReviewedByType(),
                request.getRejectionReason(),
                request.getSubmittedAt(),
                request.getReviewedAt()
        );
    }

    public RegistrationSummaryResponse toSummaryResponse(RegistrationRequest request) {
        User user = request.getUser();
        return new RegistrationSummaryResponse(
                request.getId(),
                user.getFullName(),
                user.getEmail(),
                request.getCentre().getId(),
                request.getCentre().getName(),
                user.getGroup() != null ? user.getGroup().getId() : null,
                user.getResidenceStatus().name(),
                request.getStatus().name(),
                request.getSubmittedAt()
        );
    }
}

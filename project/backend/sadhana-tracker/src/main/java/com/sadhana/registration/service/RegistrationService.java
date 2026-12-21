package com.sadhana.registration.service;

import com.sadhana.registration.dto.DevoteeRegistrationRequest;
import com.sadhana.registration.dto.DevoteeRegistrationResubmitRequest;
import com.sadhana.registration.dto.PreacherOnboardingRequest;
import com.sadhana.registration.dto.RegistrationOptionsResponse;
import com.sadhana.registration.dto.RegistrationStatusResponse;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;

import java.util.List;
import java.util.UUID;

/**
 * Service contract for devotee and preacher registration workflows.
 */
public interface RegistrationService {

    RegistrationStatusResponse registerDevotee(DevoteeRegistrationRequest request);

    RegistrationStatusResponse registerPreacher(PreacherOnboardingRequest request);

    RegistrationOptionsResponse getRegistrationOptions();

    RegistrationStatusResponse getMyRegistrationStatus(UUID userId);

    RegistrationStatusResponse resubmitDevoteeRegistration(UUID userId, DevoteeRegistrationResubmitRequest request);

    List<AuditHistoryItemResponse> getRegistrationHistory(UUID registrationId, AuthenticatedUser actor);
}

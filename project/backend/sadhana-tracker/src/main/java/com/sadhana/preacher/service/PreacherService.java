package com.sadhana.preacher.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.preacher.dto.DevoteeSummaryResponse;
import com.sadhana.preacher.dto.PreacherDashboardResponse;
import com.sadhana.registration.dto.RegistrationStatusResponse;
import com.sadhana.registration.dto.RegistrationSummaryResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.UUID;

/**
 * Service contract for preacher monitoring, registration approvals, and onboarding decisions.
 */
public interface PreacherService {

    PreacherDashboardResponse getDashboard(UUID preacherId);

    Page<DevoteeSummaryResponse> listAssignedCounselees(UUID preacherId, Pageable pageable);

    Page<DevoteeSummaryResponse> listCentreResidents(UUID preacherId, Pageable pageable);

    Page<RegistrationSummaryResponse> listPendingDevoteeRegistrations(UUID preacherId, Pageable pageable);

    RegistrationStatusResponse decideDevoteeRegistration(
            UUID preacherId, UUID registrationId, DecisionRequest request);

    Page<RegistrationSummaryResponse> listPendingPreacherOnboarding(UUID preacherId, Pageable pageable);

    RegistrationStatusResponse decidePreacherOnboarding(
            UUID preacherId, UUID registrationId, DecisionRequest request);
}

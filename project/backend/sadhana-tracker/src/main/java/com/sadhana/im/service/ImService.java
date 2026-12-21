package com.sadhana.im.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.im.dto.ImAppointmentCreateRequest;
import com.sadhana.im.dto.ImAppointmentResponse;
import com.sadhana.im.dto.ImAppointmentTerminateRequest;
import com.sadhana.im.dto.ImDashboardResponse;
import com.sadhana.im.dto.SevaAssignmentCreateRequest;
import com.sadhana.im.dto.SevaAssignmentUpdateRequest;
import com.sadhana.im.dto.SevaShortageItemResponse;
import com.sadhana.im.dto.SevaSlotUpdateRequest;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaChangeRequestResponse;
import com.sadhana.seva.dto.SevaCompletionResponse;
import com.sadhana.seva.dto.SevaRequestResponse;
import com.sadhana.seva.dto.SevaSlotResponse;
import com.sadhana.seva.entity.SevaRequestStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.UUID;

public interface ImService {

    ImDashboardResponse getDashboard(AuthenticatedUser imUser);

    Page<SevaRequestResponse> listRequests(
            AuthenticatedUser imUser, SevaRequestStatus status, Pageable pageable);

    SevaAssignmentResponse createAssignment(AuthenticatedUser imUser, SevaAssignmentCreateRequest request);

    SevaAssignmentResponse updateAssignment(
            AuthenticatedUser imUser, UUID assignmentId, SevaAssignmentUpdateRequest request);

    Page<SevaSlotResponse> listSlots(AuthenticatedUser imUser, Pageable pageable);

    SevaSlotResponse updateSlot(AuthenticatedUser imUser, UUID slotId, SevaSlotUpdateRequest request);

    Page<SevaCompletionResponse> listPendingCompletions(AuthenticatedUser imUser, Pageable pageable);

    SevaCompletionResponse decideCompletion(
            AuthenticatedUser imUser, UUID completionId, DecisionRequest decision);

    Page<SevaChangeRequestResponse> listChangeRequests(AuthenticatedUser imUser, Pageable pageable);

    SevaChangeRequestResponse decideChangeRequest(
            AuthenticatedUser imUser, UUID changeRequestId, DecisionRequest decision);

    Page<SevaShortageItemResponse> listShortages(
            AuthenticatedUser imUser, LocalDate fromDate, LocalDate toDate, Pageable pageable);

    ImAppointmentResponse getCurrentAppointment(AuthenticatedUser actor, UUID centreId);

    Page<ImAppointmentResponse> getAppointmentHistory(
            AuthenticatedUser actor, UUID centreId, Pageable pageable);

    ImAppointmentResponse appointIm(AuthenticatedUser actor, ImAppointmentCreateRequest request);

    ImAppointmentResponse terminateAppointment(
            AuthenticatedUser actor, UUID appointmentId, ImAppointmentTerminateRequest request);
}

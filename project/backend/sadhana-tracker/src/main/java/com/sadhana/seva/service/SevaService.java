package com.sadhana.seva.service;

import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentChangeCreateRequest;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaCatalogueItemResponse;
import com.sadhana.seva.dto.SevaChangeRequestResponse;
import com.sadhana.seva.dto.SevaCompletionReportRequest;
import com.sadhana.seva.dto.SevaCompletionResponse;
import com.sadhana.seva.dto.SevaRequestCreate;
import com.sadhana.seva.dto.SevaRequestResponse;
import com.sadhana.seva.dto.SevaRequestUpdate;
import com.sadhana.seva.dto.SevaSlotResponse;
import com.sadhana.seva.dto.WeeklySevaRosterResponse;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public interface SevaService {

    Page<SevaCatalogueItemResponse> listCatalogue(UUID centreId, Pageable pageable);

    Page<SevaSlotResponse> listSlots(UUID centreId, Pageable pageable);

    SevaRequestResponse submitRequest(AuthenticatedUser actor, SevaRequestCreate request);

    Page<SevaRequestResponse> listMyRequests(UUID devoteeId, Pageable pageable);

    SevaRequestResponse updateMyRequest(AuthenticatedUser actor, UUID requestId, SevaRequestUpdate update);

    void withdrawMyRequest(AuthenticatedUser actor, UUID requestId);

    List<AuditHistoryItemResponse> getRequestHistory(AuthenticatedUser actor, UUID requestId);

    WeeklySevaRosterResponse getWeeklyRoster(UUID centreId, LocalDate weekStartDate);

    Page<SevaAssignmentResponse> listMyAssignments(UUID devoteeId, Pageable pageable);

    SevaAssignmentResponse getAssignmentDetails(AuthenticatedUser actor, UUID assignmentId);

    List<AuditHistoryItemResponse> getAssignmentHistory(AuthenticatedUser actor, UUID assignmentId);

    SevaChangeRequestResponse requestAssignmentChange(
            AuthenticatedUser actor, UUID assignmentId, SevaAssignmentChangeCreateRequest request);

    SevaCompletionResponse reportCompletion(
            AuthenticatedUser actor, UUID assignmentId, SevaCompletionReportRequest request);

    Page<SevaCompletionResponse> listMyCompletions(UUID devoteeId, Pageable pageable);
}

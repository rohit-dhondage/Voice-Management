package com.sadhana.seva.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.ReplacementCandidateResponse;
import com.sadhana.seva.dto.ReplacementRequestCreate;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaAvailabilityItemResponse;
import com.sadhana.seva.dto.SevaBookingRequest;
import com.sadhana.seva.dto.SevaReplacementResponse;
import com.sadhana.seva.dto.SevaWeekStatusResponse;
import com.sadhana.seva.dto.WeeklySevaProgressResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Seva v2 service contract: direct FCFS booking, On Break weekly minimum, and devotee-to-devotee replacement.
 */
public interface SevaV2Service {

    SevaWeekStatusResponse getWeekStatus(LocalDate weekStartDate);

    List<SevaAvailabilityItemResponse> getAvailability(AuthenticatedUser actor, LocalDate date);

    SevaAssignmentResponse bookSeva(AuthenticatedUser actor, SevaBookingRequest request);

    WeeklySevaProgressResponse getMyWeeklyProgress(AuthenticatedUser actor, LocalDate weekStartDate);

    List<ReplacementCandidateResponse> getReplacementCandidates(AuthenticatedUser actor, UUID assignmentId);

    SevaReplacementResponse createReplacementRequest(
            AuthenticatedUser actor, UUID assignmentId, ReplacementRequestCreate request);

    Page<SevaReplacementResponse> listIncomingReplacements(AuthenticatedUser actor, Pageable pageable);

    Page<SevaReplacementResponse> listOutgoingReplacements(AuthenticatedUser actor, Pageable pageable);

    SevaReplacementResponse decideReplacementRequest(
            AuthenticatedUser actor, UUID replacementId, DecisionRequest decision);

    SevaReplacementResponse cancelReplacementRequest(AuthenticatedUser actor, UUID replacementId);
}

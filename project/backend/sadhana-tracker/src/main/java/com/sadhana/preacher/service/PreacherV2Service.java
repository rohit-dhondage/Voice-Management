package com.sadhana.preacher.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.preacher.dto.MonitoredDevoteeItemResponse;
import com.sadhana.preacher.dto.PreacherRequestDataResponse;
import com.sadhana.preacher.dto.PromoteGroupRequest;
import com.sadhana.preacher.dto.ResidenceStatusUpdateRequest;
import com.sadhana.preacher.dto.SuspendDevoteeRequest;
import com.sadhana.sadhana.dto.AnalyticsPeriod;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse;
import com.sadhana.sadhana.dto.SadhanaWeekResponse;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.user.dto.UserProfileResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * v0.4.0 preacher monitoring and devotee lifecycle controls.
 */
public interface PreacherV2Service {

    Page<MonitoredDevoteeItemResponse> listMonitoredDevotees(
            UUID preacherId, UUID groupId, String search, Pageable pageable);

    UserProfileResponse suspendDevotee(UUID preacherId, UUID devoteeId, SuspendDevoteeRequest request);

    UserProfileResponse reactivateDevotee(UUID preacherId, UUID devoteeId, SuspendDevoteeRequest request);

    UserProfileResponse updateResidenceStatus(
            UUID preacherId, UUID devoteeId, ResidenceStatusUpdateRequest request);

    UserProfileResponse promoteCounselee(UUID preacherId, UUID devoteeId, PromoteGroupRequest request);

    List<SadhanaWeekResponse> getDevoteeSadhanaHistory(
            UUID preacherId, UUID devoteeId, LocalDate fromDate, LocalDate toDate);

    SadhanaAnalyticsResponse getDevoteeAnalytics(
            UUID preacherId, UUID devoteeId, AnalyticsPeriod period);

    Page<SevaAssignmentResponse> getDevoteeSevaHistory(
            UUID preacherId, UUID devoteeId, Pageable pageable);

    Page<PreacherRequestDataResponse> listPendingRequests(UUID preacherId, Pageable pageable);

    PreacherRequestDataResponse decidePendingRequest(UUID preacherId, UUID requestId, DecisionRequest decision);
}

package com.sadhana.sadhana.service;

import com.sadhana.sadhana.dto.SadhanaActivityDefinitionResponse;
import com.sadhana.sadhana.dto.SadhanaEntryCorrectRequest;
import com.sadhana.sadhana.dto.SadhanaEntryCreateRequest;
import com.sadhana.sadhana.dto.SadhanaEntryResponse;
import com.sadhana.sadhana.dto.SadhanaScoreSummaryResponse;
import com.sadhana.sadhana.dto.SadhanaStatsResponse;
import com.sadhana.sadhana.dto.SadhanaWeekResponse;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public interface SadhanaService {

    List<SadhanaActivityDefinitionResponse> listActivities(UUID userId);

    SadhanaWeekResponse getCurrentWeek(UUID userId);

    SadhanaWeekResponse getWeek(UUID userId, LocalDate weekStartDate);

    SadhanaEntryResponse submitEntry(UUID userId, SadhanaEntryCreateRequest request);

    SadhanaEntryResponse correctEntry(UUID userId, UUID entryId, SadhanaEntryCorrectRequest request);

    List<AuditHistoryItemResponse> getEntryAuditHistory(UUID entryId, AuthenticatedUser actor);

    Page<SadhanaEntryResponse> getHistory(UUID userId, LocalDate fromDate, LocalDate toDate, Pageable pageable);

    SadhanaScoreSummaryResponse getScoreSummary(UUID userId);

    SadhanaStatsResponse getMyStats(UUID userId);
}

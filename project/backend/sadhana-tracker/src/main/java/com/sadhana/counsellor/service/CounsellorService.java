package com.sadhana.counsellor.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.counsellor.dto.CounsellorChangeCreateRequest;
import com.sadhana.counsellor.dto.CounsellorChangeResponse;
import com.sadhana.registration.dto.CounsellorSummaryResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.UUID;

public interface CounsellorService {

    Page<CounsellorSummaryResponse> listAvailableCounsellors(UUID centreId, Pageable pageable);

    CounsellorChangeResponse submitChangeRequest(UUID devoteeId, CounsellorChangeCreateRequest request);

    Page<CounsellorChangeResponse> listMyRequests(UUID devoteeId, Pageable pageable);

    Page<CounsellorChangeResponse> listPendingForCounsellor(UUID counsellorId, Pageable pageable);

    CounsellorChangeResponse decideChangeRequest(UUID counsellorId, UUID requestId, DecisionRequest decision);

    void cancelChangeRequest(UUID devoteeId, UUID requestId);
}

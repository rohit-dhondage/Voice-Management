package com.sadhana.centre.service;

import com.sadhana.centre.dto.CentreTransferCreateRequest;
import com.sadhana.centre.dto.CentreTransferResponse;
import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.List;
import java.util.UUID;

public interface CentreTransferService {

    CentreTransferResponse submitTransferRequest(UUID userId, CentreTransferCreateRequest request);

    Page<CentreTransferResponse> listMyTransferRequests(UUID userId, Pageable pageable);

    Page<CentreTransferResponse> listPendingForPreacher(UUID preacherId, Pageable pageable);

    CentreTransferResponse decideTransferRequest(UUID preacherId, UUID requestId, DecisionRequest decision);

    List<AuditHistoryItemResponse> getMyCentreHistory(UUID userId);
}

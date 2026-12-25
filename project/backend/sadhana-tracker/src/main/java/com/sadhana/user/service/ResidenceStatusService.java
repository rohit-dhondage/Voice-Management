package com.sadhana.user.service;

import com.sadhana.common.dto.DecisionRequest;
import com.sadhana.user.dto.ResidenceStatusChangeCreateRequest;
import com.sadhana.user.dto.ResidenceStatusChangeResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.UUID;

public interface ResidenceStatusService {

    ResidenceStatusChangeResponse submitRequest(UUID userId, ResidenceStatusChangeCreateRequest request);

    Page<ResidenceStatusChangeResponse> listMyRequests(UUID userId, Pageable pageable);

    Page<ResidenceStatusChangeResponse> listPendingForCounsellor(UUID counsellorId, Pageable pageable);

    ResidenceStatusChangeResponse decideRequest(UUID counsellorId, UUID requestId, DecisionRequest decision);

    void cancelRequest(UUID userId, UUID requestId);
}

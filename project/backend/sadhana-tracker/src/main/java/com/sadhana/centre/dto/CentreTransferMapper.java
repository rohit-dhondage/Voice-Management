package com.sadhana.centre.dto;

import com.sadhana.centre.entity.CentreTransferRequest;
import org.springframework.stereotype.Component;

@Component
public class CentreTransferMapper {

    public CentreTransferResponse toResponse(CentreTransferRequest req) {
        return new CentreTransferResponse(
                req.getId(),
                req.getUser().getId(),
                req.getSourceCentre().getId(),
                req.getDestinationCentre().getId(),
                req.getStatus().name(),
                req.getReason(),
                req.getDecisionReason(),
                req.getCreatedAt()
        );
    }
}

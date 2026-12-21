package com.sadhana.counsellor.dto;

import com.sadhana.counsellor.entity.CounsellorChangeRequest;
import org.springframework.stereotype.Component;

@Component
public class CounsellorMapper {

    public CounsellorChangeResponse toResponse(CounsellorChangeRequest req) {
        return new CounsellorChangeResponse(
                req.getId(),
                req.getDevotee().getId(),
                req.getCurrentCounsellor().getId(),
                req.getRequestedCounsellor().getId(),
                req.getRequestedCounsellor().getFullName(),
                req.getStatus().name(),
                req.getReason(),
                req.getDecisionReason(),
                req.getCreatedAt(),
                req.getUpdatedAt()
        );
    }
}

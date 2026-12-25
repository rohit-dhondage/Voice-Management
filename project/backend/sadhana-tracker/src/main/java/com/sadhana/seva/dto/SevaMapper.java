package com.sadhana.seva.dto;

import com.sadhana.seva.entity.SevaAssignment;
import com.sadhana.seva.entity.SevaAssignmentChangeRequest;
import com.sadhana.seva.entity.SevaAuditHistory;
import com.sadhana.seva.entity.SevaCatalogueItem;
import com.sadhana.seva.entity.SevaCompletionReport;
import com.sadhana.seva.entity.SevaRequest;
import com.sadhana.seva.entity.SevaSlot;
import com.sadhana.user.dto.AuditHistoryItemResponse;
import org.springframework.stereotype.Component;

@Component
public class SevaMapper {

    public SevaCatalogueItemResponse toCatalogueResponse(SevaCatalogueItem item) {
        return new SevaCatalogueItemResponse(
                item.getId(),
                item.getName(),
                item.getDescription(),
                item.isActive()
        );
    }

    public SevaSlotResponse toSlotResponse(SevaSlot slot, Integer assignedCount) {
        return new SevaSlotResponse(
                slot.getId(),
                slot.getName(),
                slot.getStartTime(),
                slot.getEndTime(),
                slot.getCapacity(),
                assignedCount,
                slot.isActive()
        );
    }

    public SevaRequestResponse toRequestResponse(SevaRequest req) {
        return new SevaRequestResponse(
                req.getId(),
                req.getDevoteeId(),
                req.getDevoteeName(),
                req.getSevaId(),
                req.getSevaName(),
                req.getSlotId(),
                req.getSlotName(),
                req.getRequestedDate(),
                req.getStatus().name(),
                req.getRemarks(),
                req.getCreatedAt()
        );
    }

    public SevaAssignmentResponse toAssignmentResponse(SevaAssignment a) {
        return new SevaAssignmentResponse(
                a.getId(),
                a.getDevoteeId(),
                a.getDevoteeName(),
                a.getSevaId(),
                a.getSevaName(),
                a.getAssignmentDate(),
                a.getSlot() != null ? toSlotResponse(a.getSlot(), null) : null,
                a.getStatus().name()
        );
    }

    public SevaChangeRequestResponse toChangeResponse(SevaAssignmentChangeRequest cr) {
        return new SevaChangeRequestResponse(
                cr.getId(),
                cr.getAssignmentId(),
                cr.getDevoteeId(),
                cr.getRequestedSlotId(),
                cr.getRequestedDate(),
                cr.getStatus().name(),
                cr.getReason(),
                cr.getDecisionReason(),
                cr.getCreatedAt()
        );
    }

    public SevaCompletionResponse toCompletionResponse(SevaCompletionReport report) {
        return new SevaCompletionResponse(
                report.getId(),
                report.getAssignmentId(),
                report.isCompleted(),
                report.getReportedAt(),
                report.getVerificationStatus().name(),
                report.getRemarks(),
                report.getRejectionReason()
        );
    }

    public AuditHistoryItemResponse toAuditResponse(SevaAuditHistory h) {
        return new AuditHistoryItemResponse(
                h.getId(),
                h.getAction(),
                h.getActorId(),
                h.getActorName(),
                h.getPreviousValue(),
                h.getNewValue(),
                h.getReason(),
                h.getCreatedAt()
        );
    }
}

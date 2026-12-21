package com.sadhana.centre.entity;

/**
 * Two-stage approval status for centre transfer requests (SRS 4.2).
 */
public enum CentreTransferStatus {
    PENDING_CURRENT_COUNSELLOR,
    PENDING_DESTINATION_PREACHER,
    APPROVED,
    REJECTED
}

package com.sadhana.user.entity;

/**
 * Account lifecycle statuses enforced by the backend.
 */
public enum AccountStatus {
    PENDING_APPROVAL,
    ACTIVE,
    REJECTED,
    SUSPENDED,
    DEACTIVATED
}

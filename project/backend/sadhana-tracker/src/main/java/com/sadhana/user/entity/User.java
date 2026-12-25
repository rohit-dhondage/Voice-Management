package com.sadhana.user.entity;

import com.sadhana.centre.entity.Centre;
import com.sadhana.common.entity.BaseAuditEntity;
import com.sadhana.group.entity.SadhanaGroup;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

/**
 * Core user account entity shared across Devotees, Preachers, and IMs.
 * Every user has one account and one permanent centre-prefixed Member ID (uniqueId).
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "users")
public class User extends BaseAuditEntity {

    @Column(name = "unique_id", nullable = false, unique = true, length = 32)
    private String uniqueId;

    @Column(name = "full_name", nullable = false, length = 120)
    private String fullName;

    @Column(name = "email", length = 160)
    private String email;

    @Column(name = "mobile_number", nullable = false, unique = true, length = 20)
    private String mobileNumber;

    @Enumerated(EnumType.STRING)
    @Column(name = "role", nullable = false, length = 20)
    private UserRole role = UserRole.DEVOTEE;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "centre_id", nullable = false)
    private Centre centre;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "group_id")
    private SadhanaGroup group;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "counsellor_id")
    private User counsellor;

    @Enumerated(EnumType.STRING)
    @Column(name = "residence_status", nullable = false, length = 32)
    private ResidenceStatus residenceStatus = ResidenceStatus.ACTIVE_RESIDENT;

    @Enumerated(EnumType.STRING)
    @Column(name = "account_status", nullable = false, length = 32)
    private AccountStatus accountStatus = AccountStatus.PENDING_APPROVAL;

    @Column(name = "active_im", nullable = false)
    private boolean activeIm = false;

    @Column(name = "on_break", nullable = false)
    private boolean onBreak = false;

    @Column(name = "daily_sadhana_reminder_enabled", nullable = false)
    private boolean dailySadhanaReminderEnabled = true;

    @Column(name = "profile_photo_url", length = 500)
    private String profilePhotoUrl;

    @Column(name = "rejection_reason", length = 500)
    private String rejectionReason;

    /**
     * Effective API role string: returns "IM" when a devotee holds an active IM appointment.
     */
    public String getEffectiveRole() {
        return activeIm ? "IM" : role.name();
    }
}

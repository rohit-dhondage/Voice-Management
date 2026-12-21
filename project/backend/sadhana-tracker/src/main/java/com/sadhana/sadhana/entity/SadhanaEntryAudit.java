package com.sadhana.sadhana.entity;

import com.sadhana.common.entity.BaseAuditEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

import java.util.UUID;

/**
 * Immutable audit record for every pre-lock correction made to a Sadhana entry.
 */
@Getter
@Setter
@NoArgsConstructor
@Entity
@Table(name = "sadhana_entry_audits")
public class SadhanaEntryAudit extends BaseAuditEntity {

    @Column(name = "entry_id", nullable = false, updatable = false)
    private UUID entryId;

    @Column(name = "action", nullable = false, updatable = false, length = 32)
    private String action;

    @Column(name = "modified_by_id", nullable = false, updatable = false)
    private UUID modifiedById;

    @Column(name = "modified_by_name", nullable = false, updatable = false, length = 120)
    private String modifiedByName;

    @Column(name = "original_entry", updatable = false, columnDefinition = "TEXT")
    private String originalEntry;

    @Column(name = "corrected_entry", updatable = false, columnDefinition = "TEXT")
    private String correctedEntry;

    @Column(name = "reason", updatable = false, length = 500)
    private String reason;

    public SadhanaEntryAudit(
            UUID entryId,
            String action,
            UUID modifiedById,
            String modifiedByName,
            String originalEntry,
            String correctedEntry,
            String reason
    ) {
        this.entryId = entryId;
        this.action = action;
        this.modifiedById = modifiedById;
        this.modifiedByName = modifiedByName;
        this.originalEntry = originalEntry;
        this.correctedEntry = correctedEntry;
        this.reason = reason;
    }
}

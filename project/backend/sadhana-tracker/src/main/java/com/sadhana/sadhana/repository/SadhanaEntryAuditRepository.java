package com.sadhana.sadhana.repository;

import com.sadhana.sadhana.entity.SadhanaEntryAudit;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface SadhanaEntryAuditRepository extends JpaRepository<SadhanaEntryAudit, UUID> {

    List<SadhanaEntryAudit> findByEntryIdOrderByCreatedAtDesc(UUID entryId);
}

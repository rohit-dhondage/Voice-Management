package com.sadhana.user.repository;

import com.sadhana.user.entity.AccountDeletionRequest;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface AccountDeletionRequestRepository extends JpaRepository<AccountDeletionRequest, UUID> {

    boolean existsByUserIdAndStatus(UUID userId, String status);

    List<AccountDeletionRequest> findByStatusOrderByCreatedAtAsc(String status);
}

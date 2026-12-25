package com.sadhana.user.repository;

import com.sadhana.user.entity.UserBreakPeriod;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface UserBreakPeriodRepository extends JpaRepository<UserBreakPeriod, UUID> {

    Optional<UserBreakPeriod> findTopByUserIdAndEndDateIstIsNullOrderByStartDateIstDesc(UUID userId);

    List<UserBreakPeriod> findByUserId(UUID userId);
}

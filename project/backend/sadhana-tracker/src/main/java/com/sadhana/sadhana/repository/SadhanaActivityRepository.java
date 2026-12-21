package com.sadhana.sadhana.repository;

import com.sadhana.sadhana.entity.SadhanaActivity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface SadhanaActivityRepository extends JpaRepository<SadhanaActivity, UUID> {

    List<SadhanaActivity> findByActiveTrueOrderByDisplayOrderAsc();
}

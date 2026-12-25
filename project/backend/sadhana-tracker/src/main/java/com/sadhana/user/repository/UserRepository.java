package com.sadhana.user.repository;

import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.entity.UserRole;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Optional;
import java.util.UUID;

public interface UserRepository extends JpaRepository<User, UUID> {

    Optional<User> findByMobileNumber(String mobileNumber);

    boolean existsByMobileNumber(String mobileNumber);

    @Query("""
            SELECT u FROM User u
            LEFT JOIN FETCH u.centre
            LEFT JOIN FETCH u.group
            LEFT JOIN FETCH u.counsellor
            WHERE u.id = :id
            """)
    Optional<User> findWithDetailsById(@Param("id") UUID id);

    Page<User> findByRoleAndAccountStatusOrderByFullNameAsc(
            UserRole role, AccountStatus accountStatus, Pageable pageable);

    Page<User> findByRoleAndCentreIdAndAccountStatusOrderByFullNameAsc(
            UserRole role, UUID centreId, AccountStatus accountStatus, Pageable pageable);

    Page<User> findByCounsellorIdAndAccountStatusOrderByFullNameAsc(
            UUID counsellorId, AccountStatus accountStatus, Pageable pageable);

    Page<User> findByCentreIdAndResidenceStatusAndAccountStatusOrderByFullNameAsc(
            UUID centreId, ResidenceStatus residenceStatus, AccountStatus accountStatus, Pageable pageable);

    long countByCounsellorIdAndAccountStatus(UUID counsellorId, AccountStatus accountStatus);

    long countByCentreIdAndResidenceStatusAndAccountStatus(
            UUID centreId, ResidenceStatus residenceStatus, AccountStatus accountStatus);

    java.util.List<User> findByCentreIdAndRoleAndAccountStatusAndResidenceStatus(
            UUID centreId, UserRole role, AccountStatus accountStatus, ResidenceStatus residenceStatus);

    java.util.List<User> findByCounsellorIdOrderByFullNameAsc(UUID counsellorId);

    java.util.List<User> findByCentreIdAndRoleOrderByFullNameAsc(UUID centreId, UserRole role);
}

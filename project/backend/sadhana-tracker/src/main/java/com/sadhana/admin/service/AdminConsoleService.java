package com.sadhana.admin.service;

import com.sadhana.admin.dto.AdminAppConfigUpdateRequest;
import com.sadhana.admin.dto.AdminChangeMobileRequest;
import com.sadhana.admin.dto.AdminCreateCentreRequest;
import com.sadhana.admin.dto.AdminDashboardResponse;
import com.sadhana.admin.dto.AdminOverrideDecisionRequest;
import com.sadhana.admin.dto.AdminReasonRequest;
import com.sadhana.admin.dto.AdminRequestItemResponse;
import com.sadhana.admin.dto.AdminUpdateCentreRequest;
import com.sadhana.admin.dto.AssignHeadPreacherRequest;
import com.sadhana.admin.dto.BulkCounsellorReassignRequest;
import com.sadhana.admin.entity.AdminAuditLog;
import com.sadhana.admin.entity.AppConfigEntity;
import com.sadhana.admin.security.AdminPrincipal;
import com.sadhana.centre.entity.Centre;
import com.sadhana.user.dto.UserProfileResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.time.Instant;
import java.util.UUID;

public interface AdminConsoleService {

    Page<Centre> listCentres(Pageable pageable);

    Centre createCentre(AdminPrincipal admin, AdminCreateCentreRequest request);

    Centre updateCentre(AdminPrincipal admin, UUID centreId, AdminUpdateCentreRequest request);

    Centre assignHeadPreacher(AdminPrincipal admin, UUID centreId, AssignHeadPreacherRequest request);

    Page<AdminRequestItemResponse> listRequests(
            String type, String status, UUID centreId, Integer olderThanDays, Pageable pageable);

    AdminRequestItemResponse getRequest(String type, UUID id);

    AdminRequestItemResponse decideRequest(
            AdminPrincipal admin, String type, UUID id, AdminOverrideDecisionRequest request);

    Page<UserProfileResponse> searchUsers(
            String search, String role, String status, UUID centreId, Pageable pageable);

    UserProfileResponse getUser(UUID userId);

    UserProfileResponse suspendUser(AdminPrincipal admin, UUID userId, AdminReasonRequest request);

    UserProfileResponse reactivateUser(AdminPrincipal admin, UUID userId, AdminReasonRequest request);

    UserProfileResponse deactivateUser(AdminPrincipal admin, UUID userId, AdminReasonRequest request);

    void forceLogout(AdminPrincipal admin, UUID userId);

    UserProfileResponse changeMobile(AdminPrincipal admin, UUID userId, AdminChangeMobileRequest request);

    UserProfileResponse promoteToPreacher(AdminPrincipal admin, UUID userId, AdminReasonRequest request);

    int bulkReassignCounsellees(AdminPrincipal admin, BulkCounsellorReassignRequest request);

    AppConfigEntity getAppConfig();

    AppConfigEntity updateAppConfig(AdminPrincipal admin, AdminAppConfigUpdateRequest request);

    Page<AdminAuditLog> listAuditLogs(
            String actor, String action, String entityType, Instant from, Instant to, Pageable pageable);

    AdminDashboardResponse getDashboard();
}

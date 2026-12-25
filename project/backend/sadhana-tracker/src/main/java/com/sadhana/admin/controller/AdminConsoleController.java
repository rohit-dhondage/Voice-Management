package com.sadhana.admin.controller;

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
import com.sadhana.admin.service.AdminConsoleService;
import com.sadhana.centre.entity.Centre;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.user.dto.UserProfileResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Developer/Administrator web console endpoints (/api/v1/admin/**).
 */
@Validated
@RestController
@RequestMapping("/api/v1/admin")
public class AdminConsoleController {

    private final AdminConsoleService adminConsoleService;

    public AdminConsoleController(AdminConsoleService adminConsoleService) {
        this.adminConsoleService = adminConsoleService;
    }

    @GetMapping("/centres")
    public ApiResponse<List<Centre>> listCentres(
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Centres retrieved",
                adminConsoleService.listCentres(PageRequest.of(page, size)));
    }

    @PostMapping("/centres")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<Centre> createCentre(
            @AuthenticationPrincipal AdminPrincipal admin,
            @Valid @RequestBody AdminCreateCentreRequest request
    ) {
        return ApiResponse.ok("Centre created", adminConsoleService.createCentre(admin, request));
    }

    @PatchMapping("/centres/{id}")
    public ApiResponse<Centre> updateCentre(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id,
            @Valid @RequestBody AdminUpdateCentreRequest request
    ) {
        return ApiResponse.ok("Centre updated", adminConsoleService.updateCentre(admin, id, request));
    }

    @PostMapping("/centres/{id}/head-preacher")
    public ApiResponse<Centre> assignHeadPreacher(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id,
            @Valid @RequestBody AssignHeadPreacherRequest request
    ) {
        return ApiResponse.ok("Head Preacher assigned",
                adminConsoleService.assignHeadPreacher(admin, id, request));
    }

    @GetMapping("/requests")
    public ApiResponse<List<AdminRequestItemResponse>> listRequests(
            @RequestParam(required = false) String type,
            @RequestParam(defaultValue = "PENDING") String status,
            @RequestParam(required = false) UUID centreId,
            @RequestParam(required = false) Integer olderThanDays,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Requests retrieved",
                adminConsoleService.listRequests(type, status, centreId, olderThanDays, PageRequest.of(page, size)));
    }

    @GetMapping("/requests/{type}/{id}")
    public ApiResponse<AdminRequestItemResponse> getRequest(
            @PathVariable String type,
            @PathVariable UUID id
    ) {
        return ApiResponse.ok("Request retrieved", adminConsoleService.getRequest(type, id));
    }

    @PostMapping("/requests/{type}/{id}/decision")
    public ApiResponse<AdminRequestItemResponse> decideRequest(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable String type,
            @PathVariable UUID id,
            @Valid @RequestBody AdminOverrideDecisionRequest request
    ) {
        return ApiResponse.ok("Admin decision recorded",
                adminConsoleService.decideRequest(admin, type, id, request));
    }

    @GetMapping("/users")
    public ApiResponse<List<UserProfileResponse>> searchUsers(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) String role,
            @RequestParam(required = false) String status,
            @RequestParam(required = false) UUID centreId,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Users retrieved",
                adminConsoleService.searchUsers(search, role, status, centreId, PageRequest.of(page, size)));
    }

    @GetMapping("/users/{id}")
    public ApiResponse<UserProfileResponse> getUser(@PathVariable UUID id) {
        return ApiResponse.ok("User retrieved", adminConsoleService.getUser(id));
    }

    @PostMapping("/users/{id}/suspend")
    public ApiResponse<UserProfileResponse> suspendUser(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id,
            @Valid @RequestBody AdminReasonRequest request
    ) {
        return ApiResponse.ok("User suspended", adminConsoleService.suspendUser(admin, id, request));
    }

    @PostMapping("/users/{id}/reactivate")
    public ApiResponse<UserProfileResponse> reactivateUser(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id,
            @Valid @RequestBody AdminReasonRequest request
    ) {
        return ApiResponse.ok("User reactivated", adminConsoleService.reactivateUser(admin, id, request));
    }

    @PostMapping("/users/{id}/deactivate")
    public ApiResponse<UserProfileResponse> deactivateUser(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id,
            @Valid @RequestBody AdminReasonRequest request
    ) {
        return ApiResponse.ok("User deactivated", adminConsoleService.deactivateUser(admin, id, request));
    }

    @PostMapping("/users/{id}/force-logout")
    public ApiResponse<Void> forceLogout(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id
    ) {
        adminConsoleService.forceLogout(admin, id);
        return ApiResponse.ok("User sessions revoked");
    }

    @PostMapping("/users/{id}/change-mobile")
    public ApiResponse<UserProfileResponse> changeMobile(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id,
            @Valid @RequestBody AdminChangeMobileRequest request
    ) {
        return ApiResponse.ok("Mobile number updated", adminConsoleService.changeMobile(admin, id, request));
    }

    @PostMapping("/users/{id}/role")
    public ApiResponse<UserProfileResponse> promoteToPreacher(
            @AuthenticationPrincipal AdminPrincipal admin,
            @PathVariable UUID id,
            @Valid @RequestBody AdminReasonRequest request
    ) {
        return ApiResponse.ok("User promoted to PREACHER", adminConsoleService.promoteToPreacher(admin, id, request));
    }

    @PostMapping("/counsellor-reassignments")
    public ApiResponse<Map<String, Integer>> bulkReassign(
            @AuthenticationPrincipal AdminPrincipal admin,
            @Valid @RequestBody BulkCounsellorReassignRequest request
    ) {
        int count = adminConsoleService.bulkReassignCounsellees(admin, request);
        return ApiResponse.ok("Counselees reassigned", Map.of("reassignedCount", count));
    }

    @GetMapping("/app-config")
    public ApiResponse<AppConfigEntity> getAppConfig() {
        return ApiResponse.ok("Config retrieved", adminConsoleService.getAppConfig());
    }

    @PutMapping("/app-config")
    public ApiResponse<AppConfigEntity> updateAppConfig(
            @AuthenticationPrincipal AdminPrincipal admin,
            @Valid @RequestBody AdminAppConfigUpdateRequest request
    ) {
        return ApiResponse.ok("Config updated", adminConsoleService.updateAppConfig(admin, request));
    }

    @GetMapping("/audit-logs")
    public ApiResponse<List<AdminAuditLog>> listAuditLogs(
            @RequestParam(required = false) String actor,
            @RequestParam(required = false) String action,
            @RequestParam(required = false) String entityType,
            @RequestParam(required = false) Instant from,
            @RequestParam(required = false) Instant to,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        return ApiResponse.paginated("Audit logs retrieved",
                adminConsoleService.listAuditLogs(actor, action, entityType, from, to, PageRequest.of(page, size)));
    }

    @GetMapping("/dashboard")
    public ApiResponse<AdminDashboardResponse> getDashboard() {
        return ApiResponse.ok("Admin dashboard retrieved", adminConsoleService.getDashboard());
    }
}

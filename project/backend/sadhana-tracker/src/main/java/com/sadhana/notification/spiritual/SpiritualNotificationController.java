package com.sadhana.notification.spiritual;

import com.sadhana.common.response.ApiResponse;
import com.sadhana.notification.spiritual.SpiritualDtos.DetailResponse;
import com.sadhana.notification.spiritual.SpiritualDtos.HistoryItemResponse;
import com.sadhana.notification.spiritual.SpiritualDtos.PreferenceResponse;
import com.sadhana.notification.spiritual.SpiritualDtos.PreferenceUpdateRequest;
import com.sadhana.security.AuthenticatedUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@Validated
@RestController
@RequestMapping("/api/v1/notifications/spiritual")
public class SpiritualNotificationController {

    private final SpiritualNotificationService service;

    public SpiritualNotificationController(SpiritualNotificationService service) {
        this.service = service;
    }

    @GetMapping("/preferences")
    public ApiResponse<PreferenceResponse> getPreferences(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok("Spiritual notification preferences retrieved",
                service.getPreferences(currentUser.userId()));
    }

    @PutMapping("/preferences")
    public ApiResponse<PreferenceResponse> updatePreferences(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody PreferenceUpdateRequest request
    ) {
        return ApiResponse.ok("Spiritual notification preferences updated",
                service.updatePreferences(currentUser.userId(), request));
    }

    @GetMapping("/history")
    public ApiResponse<List<HistoryItemResponse>> getHistory(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<HistoryItemResponse> result =
                service.getHistory(currentUser.userId(), PageRequest.of(page, size));
        return ApiResponse.paginated("Spiritual notification history retrieved", result);
    }

    @GetMapping("/{id}")
    public ApiResponse<DetailResponse> getDetail(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        return ApiResponse.ok("Spiritual notification detail retrieved",
                service.getDetail(currentUser.userId(), id));
    }

    @PostMapping("/{id}/opened")
    public ApiResponse<Void> markOpened(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        service.markOpened(currentUser.userId(), id);
        return ApiResponse.ok("Opened recorded", null);
    }

    @PostMapping("/{id}/action-taken")
    public ApiResponse<Void> markActionTaken(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id
    ) {
        service.markActionTaken(currentUser.userId(), id);
        return ApiResponse.ok("Action recorded", null);
    }
}

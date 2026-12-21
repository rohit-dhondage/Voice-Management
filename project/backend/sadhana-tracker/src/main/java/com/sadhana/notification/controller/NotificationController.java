package main.java.com.sadhana.notification.controller;

import com.sadhana.common.response.ApiResponse;
import com.sadhana.notification.dto.FcmTokenDeleteRequest;
import com.sadhana.notification.dto.FcmTokenRequest;
import com.sadhana.notification.dto.NotificationResponse;
import com.sadhana.notification.dto.UnreadCountResponse;
import com.sadhana.notification.service.NotificationService;
import com.sadhana.security.AuthenticatedUser;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@Validated
@RequestMapping("/api/v1")
public class NotificationController {

    private final NotificationService notificationService;

    public NotificationController(NotificationService notificationService) {
        this.notificationService = notificationService;
    }

    // 1. Get paginated notifications for the authenticated user
    @GetMapping("/notifications")
    public ApiResponse<List<NotificationResponse>> getMyNotifications(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
        return ApiResponse.paginated(
                "Records retrieved successfully",
                notificationService.listMyNotifications(
                        currentUser.userId(),
                        PageRequest.of(page, size)));
    }

    // 2. Get unread notification count
    @GetMapping("/notifications/unread-count")
    public ApiResponse<UnreadCountResponse> getUnreadCount(
            @AuthenticationPrincipal AuthenticatedUser currentUser) {
        return ApiResponse.ok(
                "Unread count retrieved",
                notificationService.getUnreadCount(currentUser.userId()));
    }

    // 3. Mark a notification as read
    @PatchMapping("/notifications/{id}/read")
    public ApiResponse<NotificationResponse> markAsRead(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID id) {
        return ApiResponse.ok(
                "Notification updated",
                notificationService.markAsRead(currentUser.userId(), id));
    }

    // 4. Mark all notifications as read
    @PatchMapping("/notifications/read-all")
    public ApiResponse<Void> markAllAsRead(
            @AuthenticationPrincipal AuthenticatedUser currentUser) {
        notificationService.markAllAsRead(currentUser.userId());

        return ApiResponse.ok("All notifications marked as read");
    }

    // 5. Register FCM device token
    @PostMapping("/devices/fcm-token")
    public ApiResponse<Void> registerFcmToken(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody FcmTokenRequest request) {
        notificationService.registerFcmToken(currentUser.userId(), request);

        return ApiResponse.ok("Device token registered");
    }

    // 6. Remove FCM device token
    @DeleteMapping("/devices/fcm-token")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void removeFcmToken(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody FcmTokenDeleteRequest request) {
        notificationService.removeFcmToken(currentUser.userId(), request);
    }
}

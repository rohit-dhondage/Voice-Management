package com.sadhana.comeback;

import com.sadhana.comeback.ComebackDtos.StartRequest;
import com.sadhana.comeback.ComebackDtos.StatusResponse;
import com.sadhana.common.response.ApiResponse;
import com.sadhana.security.AuthenticatedUser;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;

@RestController
@RequestMapping("/api/v1/comeback")
public class ComebackController {

    private final ComebackService comebackService;

    public ComebackController(ComebackService comebackService) {
        this.comebackService = comebackService;
    }

    @GetMapping("/status")
    public ApiResponse<StatusResponse> getStatus(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        return ApiResponse.ok(
                "Comeback status retrieved",
                comebackService.getStatus(currentUser.userId(), Instant.now()));
    }

    @PostMapping("/welcome-shown")
    public ApiResponse<Void> welcomeShown(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        comebackService.markWelcomeShown(currentUser.userId(), Instant.now());
        return ApiResponse.ok("Recorded", null);
    }

    @PostMapping("/welcome-dismissed")
    public ApiResponse<Void> welcomeDismissed(
            @AuthenticationPrincipal AuthenticatedUser currentUser
    ) {
        comebackService.markWelcomeDismissed(currentUser.userId(), Instant.now());
        return ApiResponse.ok("Recorded", null);
    }

    @PostMapping("/start")
    public ApiResponse<Void> start(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestBody(required = false) StartRequest request
    ) {
        comebackService.markStarted(
                currentUser.userId(),
                request != null ? request.mode() : null,
                Instant.now());
        return ApiResponse.ok("Recorded", null);
    }
}

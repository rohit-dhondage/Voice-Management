package com.sadhana.group.controller;

import com.sadhana.common.response.ApiResponse;
import com.sadhana.group.dto.GroupSummaryResponse;
import com.sadhana.group.service.SadhanaGroupService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/**
 * REST endpoint for listing the four Sadhana groups.
 */
@RestController
@RequestMapping("/api/v1/groups")
public class GroupController {

    private final SadhanaGroupService sadhanaGroupService;

    public GroupController(SadhanaGroupService sadhanaGroupService) {
        this.sadhanaGroupService = sadhanaGroupService;
    }

    @GetMapping
    public ApiResponse<List<GroupSummaryResponse>> listGroups() {
        return ApiResponse.ok("Groups retrieved successfully", sadhanaGroupService.listActiveGroups());
    }
}

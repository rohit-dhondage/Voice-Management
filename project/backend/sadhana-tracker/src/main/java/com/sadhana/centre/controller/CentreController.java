package com.sadhana.centre.controller;

import com.sadhana.centre.dto.CentreDetailResponse;
import com.sadhana.centre.dto.CentreSummaryResponse;
import com.sadhana.centre.service.CentreService;
import com.sadhana.common.response.ApiResponse;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

/**
 * REST endpoints for VOICE centre directory and details.
 */
@Validated
@RestController
@RequestMapping("/api/v1/centres")
public class CentreController {

    private final CentreService centreService;

    public CentreController(CentreService centreService) {
        this.centreService = centreService;
    }

    @GetMapping
    public ApiResponse<List<CentreSummaryResponse>> listCentres(
            @RequestParam(defaultValue = "0") @Min(0) int page,
            @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size
    ) {
        Page<CentreSummaryResponse> result = centreService.listActiveCentres(PageRequest.of(page, size));
        return ApiResponse.paginated("Centres retrieved successfully", result);
    }

    @GetMapping("/{id}")
    public ApiResponse<CentreDetailResponse> getCentre(@PathVariable UUID id) {
        return ApiResponse.ok("Centre details retrieved", centreService.getCentreDetails(id));
    }
}

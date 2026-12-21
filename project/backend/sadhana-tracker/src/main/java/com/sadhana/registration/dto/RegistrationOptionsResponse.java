package com.sadhana.registration.dto;

import com.sadhana.centre.dto.CentreSummaryResponse;
import com.sadhana.group.dto.GroupSummaryResponse;

import java.util.List;

/**
 * Public registration form dropdown options.
 */
public record RegistrationOptionsResponse(
        List<CentreSummaryResponse> centres,
        List<GroupSummaryResponse> groups,
        List<CounsellorSummaryResponse> counsellors,
        List<String> residenceStatuses
) {
}

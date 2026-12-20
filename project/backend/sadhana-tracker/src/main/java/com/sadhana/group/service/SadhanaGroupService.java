package com.sadhana.group.service;

import com.sadhana.group.dto.GroupSummaryResponse;

import java.util.List;

/**
 * Service contract for Sadhana group queries.
 */
public interface SadhanaGroupService {

    List<GroupSummaryResponse> listActiveGroups();
}

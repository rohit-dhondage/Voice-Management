package com.sadhana.sadhana.service;

import com.sadhana.sadhana.dto.AnalyticsPeriod;
import com.sadhana.sadhana.dto.SadhanaAnalyticsResponse;

import java.util.UUID;

/**
 * Computes the complete server-authoritative Sadhana analytical dashboard
 * for a devotee. Reused identically for authorised preacher/counsellor views.
 */
public interface SadhanaAnalyticsService {

    SadhanaAnalyticsResponse getAnalytics(UUID devoteeId, AnalyticsPeriod period);
}

package com.sadhana.centre.service;

import com.sadhana.centre.dto.CentreDetailResponse;
import com.sadhana.centre.dto.CentreSummaryResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.UUID;

/**
 * Service contract for VOICE centre queries.
 */
public interface CentreService {

    Page<CentreSummaryResponse> listActiveCentres(Pageable pageable);

    CentreDetailResponse getCentreDetails(UUID id);
}

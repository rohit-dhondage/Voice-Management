package com.sadhana.im.service;

import com.sadhana.im.dto.CustomSevaCreateRequest;
import com.sadhana.im.dto.CustomSevaUpdateRequest;
import com.sadhana.im.dto.ImAppointmentResponse;
import com.sadhana.im.dto.ImAppointmentTerminateRequest;
import com.sadhana.im.dto.ImDevoteeItemResponse;
import com.sadhana.im.dto.SevaCatalogueCapacityRequest;
import com.sadhana.security.AuthenticatedUser;
import com.sadhana.seva.dto.SevaAssignmentResponse;
import com.sadhana.seva.dto.SevaCatalogueItemResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * IM v0.4.0 service contract: day view, release Seva, break management, custom Sevas, capacity edit, and self-resignation.
 */
public interface ImV2Service {

    List<SevaAssignmentResponse> getSevaDay(AuthenticatedUser imUser, LocalDate date);

    void releaseAssignment(AuthenticatedUser imUser, UUID assignmentId);

    Page<ImDevoteeItemResponse> listCentreDevotees(AuthenticatedUser imUser, Pageable pageable);

    ImDevoteeItemResponse endDevoteeBreak(AuthenticatedUser imUser, UUID devoteeId);

    SevaCatalogueItemResponse createCustomSeva(AuthenticatedUser imUser, CustomSevaCreateRequest request);

    SevaCatalogueItemResponse updateCustomSeva(AuthenticatedUser imUser, UUID sevaId, CustomSevaUpdateRequest request);

    void deleteCustomSeva(AuthenticatedUser imUser, UUID sevaId);

    SevaCatalogueItemResponse updateCatalogueCapacity(
            AuthenticatedUser imUser, UUID sevaId, SevaCatalogueCapacityRequest request);

    ImAppointmentResponse resignAsIm(AuthenticatedUser imUser, ImAppointmentTerminateRequest request);
}

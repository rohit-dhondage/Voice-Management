package com.sadhana.group.service;

import com.sadhana.group.dto.GroupSummaryResponse;
import com.sadhana.group.repository.SadhanaGroupRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional(readOnly = true)
public class SadhanaGroupServiceImpl implements SadhanaGroupService {

    private final SadhanaGroupRepository sadhanaGroupRepository;

    public SadhanaGroupServiceImpl(SadhanaGroupRepository sadhanaGroupRepository) {
        this.sadhanaGroupRepository = sadhanaGroupRepository;
    }

    @Override
    public List<GroupSummaryResponse> listActiveGroups() {
        return sadhanaGroupRepository.findByActiveTrueOrderByDisplayOrderAsc().stream()
                .map(g -> new GroupSummaryResponse(g.getId(), g.getName()))
                .toList();
    }
}

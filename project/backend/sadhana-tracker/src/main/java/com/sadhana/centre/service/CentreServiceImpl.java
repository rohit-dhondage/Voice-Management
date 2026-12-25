package com.sadhana.centre.service;

import com.sadhana.centre.dto.CentreDetailResponse;
import com.sadhana.centre.dto.CentreSummaryResponse;
import com.sadhana.centre.entity.Centre;
import com.sadhana.centre.repository.CentreRepository;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.repository.UserRepository;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

@Service
@Transactional(readOnly = true)
public class CentreServiceImpl implements CentreService {

    private final CentreRepository centreRepository;
    private final UserRepository userRepository;

    public CentreServiceImpl(CentreRepository centreRepository, UserRepository userRepository) {
        this.centreRepository = centreRepository;
        this.userRepository = userRepository;
    }

    @Override
    public Page<CentreSummaryResponse> listActiveCentres(Pageable pageable) {
        return centreRepository.findByActiveTrueOrderByNameAsc(pageable)
                .map(c -> new CentreSummaryResponse(c.getId(), c.getName(), hasActiveHead(c)));
    }

    private boolean hasActiveHead(Centre c) {
        if (c.getHeadPreacherId() == null) return false;
        return userRepository.findById(c.getHeadPreacherId())
                .map(u -> u.getAccountStatus() == AccountStatus.ACTIVE)
                .orElse(false);
    }

    @Override
    public CentreDetailResponse getCentreDetails(UUID id) {
        Centre centre = centreRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Centre", id));
        return new CentreDetailResponse(centre.getId(), centre.getName(), centre.getCity(), centre.isActive());
    }
}

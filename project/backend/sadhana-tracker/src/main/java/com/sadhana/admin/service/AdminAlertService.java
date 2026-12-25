package com.sadhana.admin.service;

import com.sadhana.admin.entity.AdminUser;
import com.sadhana.admin.repository.AdminUserRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Dispatches Developer/Admin security and queue alerts (console logger in dev; Spring Mail when configured).
 */
@Slf4j
@Service
public class AdminAlertService {

    private final AdminUserRepository adminUserRepository;

    public AdminAlertService(AdminUserRepository adminUserRepository) {
        this.adminUserRepository = adminUserRepository;
    }

    public void alertAllAdmins(String subject, String body) {
        List<String> recipients = adminUserRepository.findAll().stream()
                .filter(AdminUser::isActive)
                .map(AdminUser::getEmail)
                .toList();
        for (String email : recipients) {
            log.info("[ADMIN-EMAIL] to={} subject=\"{}\" body=\"{}\"", email, subject, body);
        }
    }
}

package com.sadhana.notification.service;

import com.sadhana.common.exception.ForbiddenOperationException;
import com.sadhana.common.exception.ResourceNotFoundException;
import com.sadhana.notification.dto.FcmTokenDeleteRequest;
import com.sadhana.notification.dto.FcmTokenRequest;
import com.sadhana.notification.dto.NotificationResponse;
import com.sadhana.notification.dto.UnreadCountResponse;
import com.sadhana.notification.entity.DeviceFcmToken;
import com.sadhana.notification.entity.Notification;
import com.sadhana.notification.repository.DeviceFcmTokenRepository;
import com.sadhana.notification.repository.NotificationRepository;
import com.sadhana.user.entity.AccountStatus;
import com.sadhana.user.entity.ResidenceStatus;
import com.sadhana.user.entity.User;
import com.sadhana.user.repository.UserRepository;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Slf4j
@Service
public class NotificationServiceImpl implements NotificationService {

    private final NotificationRepository notificationRepository;
    private final DeviceFcmTokenRepository tokenRepository;
    private final UserRepository userRepository;

    public NotificationServiceImpl(
            NotificationRepository notificationRepository,
            DeviceFcmTokenRepository tokenRepository,
            UserRepository userRepository
    ) {
        this.notificationRepository = notificationRepository;
        this.tokenRepository = tokenRepository;
        this.userRepository = userRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public Page<NotificationResponse> listMyNotifications(UUID userId, Pageable pageable) {
        return notificationRepository.findByUserIdOrderByCreatedAtDesc(userId, pageable)
                .map(this::toResponse);
    }

    @Override
    @Transactional(readOnly = true)
    public UnreadCountResponse getUnreadCount(UUID userId) {
        return new UnreadCountResponse(notificationRepository.countByUserIdAndReadFalse(userId));
    }

    @Override
    @Transactional
    public NotificationResponse markAsRead(UUID userId, UUID notificationId) {
        Notification notification = notificationRepository.findById(notificationId)
                .orElseThrow(() -> new ResourceNotFoundException("Notification", notificationId));

        if (!notification.getUserId().equals(userId)) {
            throw new ForbiddenOperationException(
                    "FORBIDDEN", "You cannot modify another user's notification.");
        }

        notification.setRead(true);
        return toResponse(notificationRepository.save(notification));
    }

    @Override
    @Transactional
    public void markAllAsRead(UUID userId) {
        notificationRepository.markAllReadByUserId(userId);
    }

    @Override
    @Transactional
    public void registerFcmToken(UUID userId, FcmTokenRequest request) {
        tokenRepository.findByToken(request.token())
                .ifPresentOrElse(existing -> {
                    existing.setUserId(userId);
                    existing.setPlatform(request.platform());
                    tokenRepository.save(existing);
                }, () -> tokenRepository.save(
                        new DeviceFcmToken(userId, request.token(), request.platform())));
    }

    @Override
    @Transactional
    public void removeFcmToken(UUID userId, FcmTokenDeleteRequest request) {
        tokenRepository.deleteByUserIdAndToken(userId, request.token());
    }

    @Override
    @Transactional
    public void notifyUser(UUID userId, String title, String body, String type, boolean mandatory) {
        notificationRepository.save(new Notification(userId, title, body, type, mandatory));
        log.debug("Notification queued for user={} type={}", userId, type);
    }

    @Override
    @Transactional
    public void notifyActiveCentreResidents(
            UUID centreId, String title, String body, String type, boolean mandatory) {
        List<User> residents = userRepository
                .findByCentreIdAndResidenceStatusAndAccountStatusOrderByFullNameAsc(
                        centreId,
                        ResidenceStatus.ACTIVE_RESIDENT,
                        AccountStatus.ACTIVE,
                        Pageable.unpaged())
                .getContent();

        if (residents.isEmpty()) {
            return;
        }

        List<Notification> batch = residents.stream()
                .map(u -> new Notification(u.getId(), title, body, type, mandatory))
                .toList();
        notificationRepository.saveAll(batch);
        log.info("Queued {} '{}' notifications for centre={}", batch.size(), type, centreId);
    }

    private NotificationResponse toResponse(Notification n) {
        return new NotificationResponse(
                n.getId(),
                n.getTitle(),
                n.getBody(),
                n.getType(),
                n.isRead(),
                n.isMandatory(),
                n.getCreatedAt()
        );
    }
}

package com.sadhana.notification.service;

import com.sadhana.notification.dto.FcmTokenDeleteRequest;
import com.sadhana.notification.dto.FcmTokenRequest;
import com.sadhana.notification.dto.NotificationResponse;
import com.sadhana.notification.dto.UnreadCountResponse;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import java.util.UUID;

public interface NotificationService {

    Page<NotificationResponse> listMyNotifications(UUID userId, Pageable pageable);

    UnreadCountResponse getUnreadCount(UUID userId);

    NotificationResponse markAsRead(UUID userId, UUID notificationId);

    void markAllAsRead(UUID userId);

    void registerFcmToken(UUID userId, FcmTokenRequest request);

    void removeFcmToken(UUID userId, FcmTokenDeleteRequest request);

    void notifyUser(UUID userId, String title, String body, String type, boolean mandatory);

    void notifyActiveCentreResidents(UUID centreId, String title, String body, String type, boolean mandatory);
}

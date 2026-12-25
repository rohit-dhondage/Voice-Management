package com.sadhana.user.service;

import org.springframework.web.multipart.MultipartFile;

/**
 * Abstraction for storing uploaded user profile photos.
 */
public interface ProfilePhotoStorageService {

    String store(MultipartFile file);
}

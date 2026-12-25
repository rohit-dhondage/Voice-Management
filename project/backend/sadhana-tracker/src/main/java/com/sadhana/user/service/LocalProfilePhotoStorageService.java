package com.sadhana.user.service;

import com.sadhana.common.exception.BadRequestException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Map;
import java.util.UUID;

/**
 * Local filesystem implementation of {@link ProfilePhotoStorageService}.
 * Enforces the v0.4.0 5 MB limit and JPEG/PNG/WebP allow-list.
 */
@Service
public class LocalProfilePhotoStorageService implements ProfilePhotoStorageService {

    private static final long MAX_BYTES = 5L * 1024L * 1024L;
    private static final Map<String, String> ALLOWED_CONTENT_TYPES = Map.of(
            "image/jpeg", "jpg",
            "image/png", "png",
            "image/webp", "webp"
    );

    private final Path uploadRoot;

    public LocalProfilePhotoStorageService(
            @Value("${app.storage.profile-photos-dir:uploads/profile-photos}") String uploadDir
    ) {
        this.uploadRoot = Path.of(uploadDir).toAbsolutePath().normalize();
    }

    @Override
    public String store(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new BadRequestException("EMPTY_FILE", "Profile photo file is required.");
        }
        if (file.getSize() > MAX_BYTES) {
            throw new BadRequestException("FILE_TOO_LARGE", "Profile photo must not exceed 5 MB.");
        }
        String contentType = file.getContentType();
        String extension = contentType != null ? ALLOWED_CONTENT_TYPES.get(contentType.toLowerCase()) : null;
        if (extension == null) {
            throw new BadRequestException(
                    "UNSUPPORTED_MEDIA_TYPE", "Only JPEG, PNG, and WebP images are allowed.");
        }

        try {
            Files.createDirectories(uploadRoot);
            String filename = UUID.randomUUID() + "." + extension;
            Path target = uploadRoot.resolve(filename);
            Files.copy(file.getInputStream(), target, StandardCopyOption.REPLACE_EXISTING);
            return "/uploads/profile-photos/" + filename;
        } catch (IOException ex) {
            throw new IllegalStateException("Failed to store profile photo", ex);
        }
    }
}

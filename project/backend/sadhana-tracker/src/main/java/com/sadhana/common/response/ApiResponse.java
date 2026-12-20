package com.sadhana.common.response;

import org.springframework.data.domain.Page;

import java.util.List;

/**
 * Standard API success response wrapper:
 * { "success": true, "message": "...", "data": ..., "meta": null | PaginationMeta }
 */
public record ApiResponse<T>(
        boolean success,
        String message,
        T data,
        PaginationMeta meta
) {
    public static <T> ApiResponse<T> ok(String message, T data) {
        return new ApiResponse<>(true, message, data, null);
    }

    public static ApiResponse<Void> ok(String message) {
        return new ApiResponse<>(true, message, null, null);
    }

    public static <T> ApiResponse<List<T>> paginated(String message, Page<T> page) {
        return new ApiResponse<>(true, message, page.getContent(), PaginationMeta.from(page));
    }
}

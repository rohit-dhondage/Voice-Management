package com.sadhana.common.response;

import org.springframework.data.domain.Page;

/**
 * Standard pagination metadata matching the OpenAPI contract.
 */
public record PaginationMeta(
        int page,
        int size,
        long totalElements,
        int totalPages
) {
    public static PaginationMeta from(Page<?> springPage) {
        return new PaginationMeta(
                springPage.getNumber(),
                springPage.getSize(),
                springPage.getTotalElements(),
                springPage.getTotalPages()
        );
    }
}
